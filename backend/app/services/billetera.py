"""Casos de uso del tag `Billetera` (RF-03, RNF-02, ADR-0006)."""

import secrets
import string
from datetime import datetime, timedelta
from typing import Any

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core import reloj
from app.core.base_datos import en_transaccion
from app.core.config import obtener_configuracion
from app.core.errores import ErrorDominio, no_encontrado
from app.repositories.auditoria import RepositorioAuditoria
from app.repositories.billetera import RepositorioBilletera
from app.schemas.billetera import (
    AcreditacionCrear,
    AcreditacionResultado,
    Billetera,
    MovimientoBilletera,
    OrdenRecarga,
    PaginaMovimientos,
)
from app.services.comun import (
    con_idempotencia,
    decodificar_cursor,
    restriccion,
    siguiente_cursor,
)

VIGENCIA_ORDEN = timedelta(hours=24)
ALFABETO_CODIGO = string.ascii_uppercase + string.digits


def _movimiento(fila) -> MovimientoBilletera:
    return MovimientoBilletera(**{k: fila[k] for k in MovimientoBilletera.model_fields})


def _orden(fila) -> OrdenRecarga:
    return OrdenRecarga(**{k: fila[k] for k in OrdenRecarga.model_fields})


async def _billetera_de(repo: RepositorioBilletera, usuario_id: Any, **kw):
    billetera = await repo.por_usuario(usuario_id, **kw)
    if not billetera:
        raise no_encontrado("El usuario no tiene billetera.")
    return dict(billetera)


async def obtener(sesion: AsyncSession, usuario) -> Billetera:
    repo = RepositorioBilletera(sesion)
    billetera = await _billetera_de(repo, usuario["id"])
    movimientos = await repo.movimientos(billetera["id"], 10, None)
    return Billetera(
        usuario_id=usuario["id"],
        saldo_centavos=billetera["saldo_centavos"],
        actualizado_en=billetera["actualizado_en"],
        ultimos_movimientos=[_movimiento(m) for m in movimientos],
    )


async def movimientos(
    sesion: AsyncSession, usuario, limite: int, cursor: str | None
) -> PaginaMovimientos:
    repo = RepositorioBilletera(sesion)
    billetera = await _billetera_de(repo, usuario["id"])
    filas = await repo.movimientos(billetera["id"], limite, decodificar_cursor(cursor))
    return PaginaMovimientos(
        items=[_movimiento(f) for f in filas],
        siguiente_cursor=siguiente_cursor(filas, limite, "creado_en"),
    )


def _orden_pendiente_existe(fila) -> ErrorDominio:
    return ErrorDominio(
        409,
        "CONFLICTO",
        f"Ya tienes una orden de recarga pendiente ({fila['codigo']}).",
        {"orden_id": str(fila["id"]), "codigo": fila["codigo"]},
    )


async def crear_orden(
    sesion: AsyncSession, usuario, monto_centavos: int
) -> OrdenRecarga:
    repo = RepositorioBilletera(sesion)

    async def transaccion():
        ahora = reloj.ahora()
        await repo.expirar_ordenes_vencidas(usuario["id"], ahora)
        pendiente = await repo.orden_pendiente(usuario["id"])
        if pendiente:
            raise _orden_pendiente_existe(pendiente)
        for _ in range(20):
            codigo = "SIM-" + "".join(secrets.choice(ALFABETO_CODIGO) for _ in range(4))
            orden = await repo.crear_orden(
                usuario["id"], codigo, monto_centavos, ahora, ahora + VIGENCIA_ORDEN
            )
            if orden:
                return orden
        raise RuntimeError("No se pudo generar un código de recarga único")

    try:
        return _orden(await en_transaccion(sesion, transaccion))
    except IntegrityError as error:
        if restriccion(error) == "ux_orden_pendiente_por_usuario":
            pendiente = await repo.orden_pendiente(usuario["id"])
            if pendiente:
                raise _orden_pendiente_existe(pendiente) from error
        raise


async def obtener_orden(sesion: AsyncSession, usuario, orden_id: Any) -> OrdenRecarga:
    repo = RepositorioBilletera(sesion)

    async def transaccion():
        await repo.expirar_ordenes_vencidas(usuario["id"], reloj.ahora())
        return await repo.orden_por_id(orden_id)

    fila = await en_transaccion(sesion, transaccion)
    if not fila or fila["usuario_id"] != usuario["id"]:
        raise no_encontrado("No se encontró la orden de recarga.")
    return _orden(fila)


def remitente_autorizado(banco: str, remitente: str) -> bool:
    dominio = remitente.rsplit("@", 1)[-1].lower()
    permitidos = obtener_configuracion().remitentes_autorizados.get(banco, [])
    return any(dominio == d or dominio.endswith("." + d) for d in permitidos)


async def acreditar(
    sesion: AsyncSession, servicio, clave: Any, datos: AcreditacionCrear
) -> tuple[int, dict]:
    repo = RepositorioBilletera(sesion)
    cuerpo = datos.model_dump(mode="json")

    async def saldo_de(usuario_id: Any) -> int:
        if usuario_id is None:
            return 0
        billetera = await repo.por_usuario(usuario_id)
        return billetera["saldo_centavos"] if billetera else 0

    def resultado(**campos) -> tuple[int, dict]:
        return 200, AcreditacionResultado(**campos).model_dump(mode="json")

    async def operacion(ahora: datetime) -> tuple[int, dict]:
        previo = await repo.comprobante_existente(
            datos.numero_comprobante, datos.mensaje_id
        )
        if previo:
            return resultado(
                aplicada=False,
                motivo="COMPROBANTE_DUPLICADO",
                orden_id=previo["orden_id"],
                saldo_centavos=await saldo_de(previo["usuario_id"]),
            )
        comprobante_id = await repo.insertar_comprobante(
            {**cuerpo, "recibido_en": datos.recibido_en}, ahora
        )
        if comprobante_id is None:  # otro worker lo insertó en paralelo
            return resultado(
                aplicada=False, motivo="COMPROBANTE_DUPLICADO", saldo_centavos=0
            )

        async def rechazar(motivo: str, orden=None) -> tuple[int, dict]:
            orden_id = orden["id"] if orden else None
            await repo.cerrar_comprobante(comprobante_id, "RECHAZADO", orden_id, motivo)
            return resultado(
                aplicada=False,
                motivo=motivo,
                orden_id=orden_id,
                saldo_centavos=await saldo_de(orden["usuario_id"] if orden else None),
            )

        if not remitente_autorizado(datos.banco, datos.remitente):
            return await rechazar("REMITENTE_NO_AUTORIZADO")
        referencia = (datos.referencia or "").strip().upper()
        orden = await repo.orden_por_codigo(referencia) if referencia else None
        if not orden or orden["estado"] in ("PAGADA", "ANULADA"):
            return await rechazar("ORDEN_NO_ENCONTRADA", orden)
        # Cuenta la fecha del correo: si se pagó a tiempo, se acredita aunque
        # la orden ya figure como EXPIRADA.
        if datos.recibido_en > orden["expira_en"]:
            return await rechazar("ORDEN_EXPIRADA", orden)
        if datos.monto_centavos != orden["monto_centavos"]:
            return await rechazar("MONTO_NO_COINCIDE", orden)

        billetera = await _billetera_de(repo, orden["usuario_id"], bloquear=True)
        movimiento = await repo.aplicar_movimiento(
            billetera,
            tipo="CREDITO",
            concepto="RECARGA",
            monto_centavos=orden["monto_centavos"],
            referencia=orden["codigo"],
            orden_id=orden["id"],
            ahora=ahora,
        )
        await repo.marcar_orden_pagada(orden["id"], ahora)
        await repo.cerrar_comprobante(comprobante_id, "APLICADO", orden["id"], None)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=servicio["id"],
            accion="RECARGA_ACREDITADA",
            entidad="ordenes_recarga",
            entidad_id=orden["id"],
            datos={
                "comprobante": datos.numero_comprobante,
                "banco": datos.banco,
                "monto_centavos": orden["monto_centavos"],
            },
        )
        return resultado(
            aplicada=True,
            movimiento_id=movimiento["id"],
            orden_id=orden["id"],
            saldo_centavos=billetera["saldo_centavos"],
        )

    return await con_idempotencia(
        sesion,
        endpoint="POST /billetera/acreditaciones",
        clave=clave,
        cuerpo={"servicio": str(servicio["id"]), **cuerpo},
        operacion=operacion,
    )
