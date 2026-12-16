"""Piezas compartidas por los casos de uso: idempotencia, paginación,
conversión de filas a esquemas y traducción de errores de unicidad."""

import base64
import binascii
import json
import math
from collections.abc import Awaitable, Callable
from datetime import datetime, timedelta
from typing import Any

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core import reloj
from app.core.base_datos import ReintentarTransaccion, en_transaccion, info_error
from app.core.errores import ErrorDominio, validacion
from app.core.seguridad import sha256_hex
from app.domain import fiscal
from app.repositories.idempotencia import RepositorioIdempotencia
from app.schemas.parqueo import SesionParqueo
from app.schemas.vehiculos import ExoneracionVehiculo, NfcVinculo, Vehiculo

RETENCION_IDEMPOTENCIA = timedelta(hours=24)


# --- Idempotencia (CONVENCIONES.md §8) --------------------------------------
def huella(cuerpo: dict) -> str:
    normalizado = json.dumps(cuerpo, sort_keys=True, separators=(",", ":"), default=str)
    return sha256_hex(normalizado)


async def con_idempotencia(
    sesion: AsyncSession,
    *,
    endpoint: str,
    clave: Any,
    cuerpo: dict,
    operacion: Callable[[datetime], Awaitable[tuple[int, dict]]],
) -> tuple[int, dict]:
    """Ejecuta `operacion` una sola vez por (endpoint, clave).

    Misma clave y mismo cuerpo → la respuesta guardada. Cuerpo distinto →
    `409 IDEMPOTENCIA_CONFLICTO`. Solo se guardan respuestas exitosas: un error
    no consume la clave. Todo ocurre en una transacción `SERIALIZABLE`.
    """
    firma = huella(cuerpo)

    async def transaccion() -> tuple[int, dict]:
        ahora = reloj.ahora()
        repo = RepositorioIdempotencia(sesion)
        previa = await repo.obtener(endpoint, clave, ahora)
        if previa:
            if previa["huella_solicitud"] != firma:
                raise ErrorDominio(
                    409,
                    "IDEMPOTENCIA_CONFLICTO",
                    "La Idempotency-Key ya se usó con un cuerpo distinto.",
                    {"clave": str(clave)},
                )
            respuesta = previa["respuesta"]
            if isinstance(respuesta, str):
                respuesta = json.loads(respuesta)
            return previa["codigo_estado"], respuesta
        codigo, respuesta = await operacion(ahora)
        guardada = await repo.guardar(
            endpoint=endpoint,
            clave=clave,
            huella=firma,
            codigo_estado=codigo,
            respuesta=respuesta,
            ahora=ahora,
            expira_en=ahora + RETENCION_IDEMPOTENCIA,
        )
        if not guardada:
            raise ReintentarTransaccion
        return codigo, respuesta

    return await en_transaccion(sesion, transaccion, serializable=True)


def restriccion(error: IntegrityError) -> str | None:
    return info_error(error)[1]


# --- Paginación por cursor (CONVENCIONES.md §7) ------------------------------
def codificar_cursor(creada_en: datetime, id_: Any) -> str:
    crudo = f"{creada_en.isoformat()}|{id_}".encode()
    return base64.urlsafe_b64encode(crudo).decode()


def decodificar_cursor(cursor: str | None) -> tuple[datetime, str] | None:
    if not cursor:
        return None
    try:
        fecha, id_ = base64.urlsafe_b64decode(cursor.encode()).decode().split("|")
        return datetime.fromisoformat(fecha), id_
    except (ValueError, binascii.Error, UnicodeDecodeError) as error:
        raise validacion("El cursor no es válido.", {"campo": "cursor"}) from error


def siguiente_cursor(filas: list, limite: int, campo_fecha: str) -> str | None:
    if len(filas) < limite:
        return None
    ultima = filas[-1]
    return codificar_cursor(ultima[campo_fecha], ultima["id"])


# --- Conversión de filas ------------------------------------------------------
def a_vehiculo(fila) -> Vehiculo:
    nfc = None
    if fila["nfc_uid"]:
        nfc = NfcVinculo(
            vehiculo_id=fila["id"],
            uid=fila["nfc_uid"],
            codigo_impreso=fila["nfc_codigo_impreso"],
            estado=fila["nfc_estado"],
            vinculado_en=fila["nfc_vinculado_en"],
            revocado_en=fila["nfc_revocado_en"],
            motivo_revocacion=fila["nfc_motivo_revocacion"],
        )
    exoneracion = None
    if fila["exoneracion"] and fila["exoneracion"] != "NINGUNA":
        hoy = reloj.ahora().astimezone(fiscal.ZONA_LOCAL).date()
        exoneracion = ExoneracionVehiculo(
            tipo=fila["exoneracion"],
            salvoconducto_codigo=fila["salvoconducto_codigo"],
            beneficiario=fila["beneficiario"],
            vigente_hasta=fila["exoneracion_vigente_hasta"],
            vigente=fiscal.exoneracion_vigente(
                fila["exoneracion"], fila["exoneracion_vigente_hasta"], hoy
            )
            != "NINGUNA",
        )
    return Vehiculo(
        id=fila["id"],
        placa=fila["placa"],
        marca=fila["marca"],
        modelo=fila["modelo"],
        anio=fila["anio"],
        color=fila["color"],
        nfc=nfc,
        exoneracion=exoneracion,
        creado_en=fila["creado_en"],
    )


def a_nfc(fila) -> NfcVinculo:
    return NfcVinculo(**{k: fila[k] for k in NfcVinculo.model_fields})


def a_sesion(fila, ahora: datetime) -> SesionParqueo:
    referencia = fila["fin_en"] or ahora
    transcurridos = max(0, int((referencia - fila["inicio_en"]).total_seconds() // 60))
    restantes = 0
    if fila["estado"] == "ACTIVA":
        restantes = max(0, math.ceil((fila["vence_en"] - ahora).total_seconds() / 60))
    return SesionParqueo(
        id=fila["id"],
        vehiculo_id=fila["vehiculo_id"],
        placa=fila["placa"],
        tramo_id=fila["tramo_id"],
        tramo_nombre=fila["tramo_nombre"],
        zona_codigo=fila["zona_codigo"],
        estado=fila["estado"],
        estado_fiscal=fiscal.estado_fiscal(fila["estado"], fila["vence_en"], ahora),
        inicio_en=fila["inicio_en"],
        vence_en=fila["vence_en"],
        fin_en=fila["fin_en"],
        minutos_transcurridos=transcurridos,
        minutos_restantes=restantes,
        tarifa_hora_centavos=fila["tarifa_hora_centavos"],
        tarifa_bloque_centavos=fila["tarifa_bloque_centavos"],
        bloque_minutos=fila["bloque_minutos"],
        maximo_minutos=fila["maximo_minutos"],
        monto_reservado_centavos=fila["monto_reservado_centavos"],
        monto_cobrado_centavos=fila["monto_cobrado_centavos"],
        reembolso_centavos=fila["reembolso_centavos"],
        exoneracion=fila["exoneracion"],
    )
