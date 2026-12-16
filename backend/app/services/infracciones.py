"""Casos de uso del tag `Infracciones` (Reglamento SIMERT, Res. 33-A-2025).

- Art. 11: cualquier usuario de la app consulta las notificaciones de una placa.
- Art. 16: el propietario puede pagar voluntariamente dentro del plazo.
- Art. 15 y 17: la administración registra la impugnación, la remisión a la
  Comisaría o la anulación.
"""

from typing import Any

from sqlalchemy.ext.asyncio import AsyncSession

from app.core import reloj
from app.core.base_datos import en_transaccion
from app.core.errores import ErrorDominio, no_encontrado, sin_permiso
from app.repositories.auditoria import RepositorioAuditoria
from app.repositories.billetera import RepositorioBilletera
from app.repositories.fiscalizacion import RepositorioFiscalizacion
from app.schemas.fiscalizacion import (
    Infraccion,
    InfraccionCambioEstado,
    PaginaInfracciones,
)
from app.services.comun import con_idempotencia, decodificar_cursor, siguiente_cursor
from app.services.fiscalizacion import a_infracciones, una_infraccion

# Transiciones permitidas por la administración (Art. 15 y 17).
TRANSICIONES = {
    "REGISTRADA": {"IMPUGNADA", "REMITIDA_COMISARIA", "ANULADA"},
    "IMPUGNADA": {"REMITIDA_COMISARIA", "ANULADA"},
    "REMITIDA_COMISARIA": {"ANULADA"},
}


def _no_existe(infraccion_id: Any) -> ErrorDominio:
    return no_encontrado(
        "No se encontró la infracción.", {"infraccion_id": str(infraccion_id)}
    )


async def por_placa(
    sesion: AsyncSession, usuario, placa: str, limite: int, cursor: str | None
) -> PaginaInfracciones:
    repo = RepositorioFiscalizacion(sesion)
    filas = await repo.infracciones_por_placa(placa, limite, decodificar_cursor(cursor))

    def publica(fila) -> bool:
        if usuario["rol"] in ("ADMIN", "CONTROLADOR"):
            return False
        return fila["propietario_id"] != usuario["id"]

    return PaginaInfracciones(
        items=await a_infracciones(repo, filas, reloj.ahora(), publica),
        siguiente_cursor=siguiente_cursor(filas, limite, "creada_en"),
    )


async def pagar(
    sesion: AsyncSession, usuario, infraccion_id: Any, clave: Any
) -> tuple[int, dict]:
    """Pago voluntario con saldo de la billetera (Art. 16 y 17 num. 4)."""
    repo = RepositorioFiscalizacion(sesion)
    billeteras = RepositorioBilletera(sesion)

    async def operacion(ahora) -> tuple[int, dict]:
        fila = await repo.infraccion(infraccion_id, bloquear=True)
        if not fila:
            raise _no_existe(infraccion_id)
        if fila["propietario_id"] != usuario["id"]:
            raise sin_permiso("Solo el propietario del vehículo puede pagar la multa.")
        if fila["estado"] not in ("REGISTRADA", "IMPUGNADA"):
            raise ErrorDominio(
                409,
                "INFRACCION_NO_PAGABLE",
                f"La infracción está {fila['estado']} y ya no se paga en la app.",
                {"estado": fila["estado"]},
            )
        # Art. 16: 10 días desde la notificación. Art. 17 num. 4: una boleta
        # impugnada se puede pagar hasta que la Comisaría resuelva.
        if fila["estado"] == "REGISTRADA" and ahora >= fila["vence_plazo_en"]:
            raise ErrorDominio(
                422,
                "PLAZO_VENCIDO",
                "Pasó el plazo de 10 días hábiles para el pago voluntario.",
                {"vence_plazo_en": fila["vence_plazo_en"].isoformat()},
            )
        billetera = await billeteras.por_usuario(usuario["id"], bloquear=True)
        saldo = billetera["saldo_centavos"] if billetera else 0
        monto = fila["monto_centavos"]
        if saldo < monto:
            raise ErrorDominio(
                422,
                "SALDO_INSUFICIENTE",
                f"Se requieren {monto} centavos y el saldo es {saldo}.",
                {"requerido_centavos": monto, "saldo_centavos": saldo},
            )
        await billeteras.aplicar_movimiento(
            dict(billetera),
            tipo="DEBITO",
            concepto="MULTA",
            monto_centavos=monto,
            referencia=f"BOLETA-{fila['numero_boleta']}",
            infraccion_id=infraccion_id,
            ahora=ahora,
        )
        await repo.cambiar_estado(infraccion_id, "PAGADA", None, ahora)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=usuario["id"],
            accion="INFRACCION_PAGADA",
            entidad="infracciones",
            entidad_id=infraccion_id,
            datos={"monto_centavos": monto, "estado_anterior": fila["estado"]},
        )
        infraccion = await una_infraccion(repo, infraccion_id, ahora)
        return 200, infraccion.model_dump(mode="json")

    return await con_idempotencia(
        sesion,
        endpoint="POST /infracciones/{infraccion_id}/pago",
        clave=clave,
        cuerpo={"usuario": str(usuario["id"]), "infraccion_id": str(infraccion_id)},
        operacion=operacion,
    )


async def cambiar_estado(
    sesion: AsyncSession, admin, infraccion_id: Any, datos: InfraccionCambioEstado
) -> Infraccion:
    repo = RepositorioFiscalizacion(sesion)

    async def transaccion() -> Infraccion:
        ahora = reloj.ahora()
        fila = await repo.infraccion(infraccion_id, bloquear=True)
        if not fila:
            raise _no_existe(infraccion_id)
        if datos.estado not in TRANSICIONES.get(fila["estado"], set()):
            raise ErrorDominio(
                409,
                "TRANSICION_INVALIDA",
                f"No se puede pasar de {fila['estado']} a {datos.estado}.",
                {"estado_actual": fila["estado"], "estado_nuevo": datos.estado},
            )
        if (
            datos.estado == "REMITIDA_COMISARIA"
            and fila["estado"] == "REGISTRADA"
            and ahora < fila["vence_plazo_en"]
        ):
            # Art. 17 num. 3: se remite cuando concluyó el término sin pago.
            raise ErrorDominio(
                409,
                "TRANSICION_INVALIDA",
                "Solo se remite a la Comisaría cuando venció el plazo.",
                {"vence_plazo_en": fila["vence_plazo_en"].isoformat()},
            )
        await repo.cambiar_estado(infraccion_id, datos.estado, datos.motivo, ahora)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=admin["id"],
            accion=f"INFRACCION_{datos.estado}",
            entidad="infracciones",
            entidad_id=infraccion_id,
            datos={"estado_anterior": fila["estado"], "motivo": datos.motivo},
        )
        return await una_infraccion(repo, infraccion_id, ahora)

    return await en_transaccion(sesion, transaccion)
