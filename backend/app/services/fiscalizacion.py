"""Casos de uso del tag `Fiscalización` (RF-04, ADR-0012)."""

from datetime import datetime, timedelta
from pathlib import Path
from typing import Any
from urllib.parse import urlencode
from zoneinfo import ZoneInfo

from sqlalchemy.ext.asyncio import AsyncSession

from app.core import reloj
from app.core.base_datos import en_transaccion
from app.core.config import obtener_configuracion
from app.core.errores import (
    ErrorDominio,
    no_encontrado,
    sin_permiso,
    validacion,
)
from app.core.seguridad import firma_valida, firmar
from app.domain import fiscal
from app.repositories.auditoria import RepositorioAuditoria
from app.repositories.fiscalizacion import RepositorioFiscalizacion
from app.repositories.parqueo import RepositorioParqueo
from app.repositories.vehiculos import RepositorioVehiculos
from app.schemas.fiscalizacion import (
    ConsultaFiscal,
    ConteoPorEstado,
    Infraccion,
    InfraccionCrear,
    InfraccionSugerida,
    PaginaInfracciones,
    PaginaVerificaciones,
    ResumenFiscalizacion,
    TurnoControlador,
    Verificacion,
)
from app.services.comun import (
    a_sesion,
    a_vehiculo,
    decodificar_cursor,
    siguiente_cursor,
)

ZONA_LOCAL = ZoneInfo("America/Guayaquil")
VIGENCIA_URL_EVIDENCIA = timedelta(minutes=15)
MAXIMO_EVIDENCIA_BYTES = 5 * 1024 * 1024
FIRMAS_IMAGEN = {
    "image/jpeg": (b"\xff\xd8\xff", "jpg"),
    "image/png": (b"\x89PNG", "png"),
}


# --- Evidencia ----------------------------------------------------------------
def url_evidencia(infraccion_id: Any, ahora: datetime) -> str:
    expira = int((ahora + VIGENCIA_URL_EVIDENCIA).timestamp())
    consulta = urlencode(
        {"expira": expira, "firma": firmar(f"{infraccion_id}:{expira}")}
    )
    base = obtener_configuracion().url_publica.rstrip("/")
    return f"{base}/v1/evidencias/{infraccion_id}?{consulta}"


def _infraccion(fila, ahora: datetime) -> Infraccion:
    datos = {k: fila[k] for k in Infraccion.model_fields if k != "evidencia_url"}
    if fila["evidencia_ruta"]:
        datos["evidencia_url"] = url_evidencia(fila["id"], ahora)
    return Infraccion(**datos)


# --- Consulta -----------------------------------------------------------------
async def consultar(
    sesion: AsyncSession,
    controlador,
    nfc_uid: str | None,
    codigo_impreso: str | None,
    placa: str | None,
) -> ConsultaFiscal:
    criterios = {
        "NFC": (nfc_uid or "").strip().upper(),
        "CODIGO": (codigo_impreso or "").strip().upper(),
        "PLACA": (placa or "").strip().upper(),
    }
    enviados = {k: v for k, v in criterios.items() if v}
    if len(enviados) != 1:
        raise validacion(
            "Envía exactamente uno de nfc_uid, codigo_impreso o placa.",
            {"campos": ["nfc_uid", "codigo_impreso", "placa"]},
        )
    metodo, valor = next(iter(enviados.items()))
    vehiculos = RepositorioVehiculos(sesion)

    async def transaccion() -> ConsultaFiscal:
        if metodo == "NFC":
            vehiculo = await vehiculos.por_nfc_activo(uid=valor)
        elif metodo == "CODIGO":
            vehiculo = await vehiculos.por_nfc_activo(codigo_impreso=valor)
        else:
            vehiculo = await vehiculos.por_placa(valor)
        if not vehiculo:
            campo = {"NFC": "nfc_uid", "CODIGO": "codigo_impreso", "PLACA": "placa"}
            raise no_encontrado(
                "No se encontró un vehículo con ese dato.", {campo[metodo]: valor}
            )
        ahora = reloj.ahora()
        fila_sesion = await RepositorioParqueo(sesion).activa_del_vehiculo(
            vehiculo["id"]
        )
        sesion_parqueo = a_sesion(fila_sesion, ahora) if fila_sesion else None
        estado = sesion_parqueo.estado_fiscal if sesion_parqueo else "SIN_SESION"
        minutos = (
            fiscal.minutos_excedidos(fila_sesion["vence_en"], ahora)
            if fila_sesion
            else 0
        )
        sugerida = None
        if estado == "VENCIDO":
            sancion = fiscal.sugerir_infraccion(minutos)
            if sancion:
                sugerida = InfraccionSugerida(**sancion.__dict__)
        await RepositorioFiscalizacion(sesion).registrar_verificacion(
            controlador_id=controlador["id"],
            vehiculo_id=vehiculo["id"],
            sesion_id=fila_sesion["id"] if fila_sesion else None,
            metodo=metodo,
            estado_fiscal=estado,
            ahora=ahora,
        )
        return ConsultaFiscal(
            consultado_por=metodo,
            vehiculo=a_vehiculo(vehiculo),
            sesion=sesion_parqueo,
            estado_fiscal=estado,
            minutos_excedidos=minutos,
            infraccion_sugerida=sugerida,
            consultado_en=ahora,
        )

    return await en_transaccion(sesion, transaccion)


async def resumen(sesion: AsyncSession, controlador) -> ResumenFiscalizacion:
    repo = RepositorioFiscalizacion(sesion)
    ahora = reloj.ahora()
    turno = await repo.turno_vigente(controlador["id"], ahora)
    if turno:
        desde = turno["inicio_en"]
    else:
        local = ahora.astimezone(ZONA_LOCAL)
        desde = local.replace(hour=0, minute=0, second=0, microsecond=0)
    conteo = await repo.conteo_por_estado(controlador["id"], desde, ahora)
    return ResumenFiscalizacion(
        turno=TurnoControlador(**dict(turno)) if turno else None,
        desde_en=desde,
        verificados=sum(conteo.values()),
        por_estado=ConteoPorEstado(**conteo),
    )


async def verificaciones(
    sesion: AsyncSession, controlador, limite: int, cursor: str | None
) -> PaginaVerificaciones:
    filas = await RepositorioFiscalizacion(sesion).verificaciones(
        controlador["id"], limite, decodificar_cursor(cursor)
    )
    return PaginaVerificaciones(
        items=[Verificacion(**dict(f)) for f in filas],
        siguiente_cursor=siguiente_cursor(filas, limite, "creada_en"),
    )


# --- Infracciones -------------------------------------------------------------
async def infracciones(
    sesion: AsyncSession, controlador, limite: int, cursor: str | None
) -> PaginaInfracciones:
    filas = await RepositorioFiscalizacion(sesion).infracciones(
        controlador["id"], limite, decodificar_cursor(cursor)
    )
    ahora = reloj.ahora()
    return PaginaInfracciones(
        items=[_infraccion(f, ahora) for f in filas],
        siguiente_cursor=siguiente_cursor(filas, limite, "creada_en"),
    )


async def registrar_infraccion(
    sesion: AsyncSession, controlador, datos: InfraccionCrear
) -> Infraccion:
    repo = RepositorioFiscalizacion(sesion)
    parqueo = RepositorioParqueo(sesion)

    async def transaccion() -> Infraccion:
        ahora = reloj.ahora()
        fila = await parqueo.obtener(datos.sesion_id, bloquear=True)
        if not fila:
            raise no_encontrado(
                "No se encontró la sesión.", {"sesion_id": str(datos.sesion_id)}
            )
        estado = fiscal.estado_fiscal(fila["estado"], fila["vence_en"], ahora)
        minutos = fiscal.minutos_excedidos(fila["vence_en"], ahora)
        sancion = fiscal.sugerir_infraccion(minutos) if estado == "VENCIDO" else None
        if not sancion:
            raise validacion(
                "La sesión no está vencida: no corresponde infracción.",
                {"estado_fiscal": estado, "minutos_excedidos": minutos},
            )
        existente = await repo.infraccion_vigente_de_sesion(datos.sesion_id)
        if existente:
            raise ErrorDominio(
                409,
                "INFRACCION_DUPLICADA",
                "La sesión ya tiene una infracción registrada.",
                {"infraccion_id": str(existente["id"])},
            )
        infraccion_id = await repo.crear_infraccion(
            {
                "sesion_id": datos.sesion_id,
                "vehiculo_id": fila["vehiculo_id"],
                "controlador_id": controlador["id"],
                "minutos_excedidos": sancion.minutos_excedidos,
                "monto_centavos": sancion.monto_centavos,
                "cepo": sancion.cepo,
                "grua": sancion.grua,
                "observacion": datos.observacion,
                "ahora": ahora,
            }
        )
        await RepositorioAuditoria(sesion).registrar(
            actor_id=controlador["id"],
            accion="INFRACCION_REGISTRADA",
            entidad="infracciones",
            entidad_id=infraccion_id,
            datos={
                "sesion_id": datos.sesion_id,
                "monto_centavos": sancion.monto_centavos,
            },
        )
        return _infraccion(await repo.infraccion(infraccion_id), ahora)

    return await en_transaccion(sesion, transaccion)


def validar_foto(contenido: bytes, tipo: str | None) -> str:
    """Devuelve la extensión o lanza el error del contrato."""
    if len(contenido) > MAXIMO_EVIDENCIA_BYTES:
        raise ErrorDominio(
            413,
            "VALIDACION_INVALIDA",
            "La foto supera el máximo de 5 MB.",
            {"campo": "foto", "maximo_bytes": MAXIMO_EVIDENCIA_BYTES},
        )
    firma = FIRMAS_IMAGEN.get(tipo or "")
    if not firma or not contenido.startswith(firma[0]):
        raise validacion(
            "La foto debe ser JPEG o PNG.", {"campo": "foto", "tipo": tipo}
        )
    return firma[1]


async def adjuntar_evidencia(
    sesion: AsyncSession,
    controlador,
    infraccion_id: Any,
    contenido: bytes,
    tipo: str | None,
) -> Infraccion:
    extension = validar_foto(contenido, tipo)
    repo = RepositorioFiscalizacion(sesion)
    carpeta = Path(obtener_configuracion().ruta_evidencias)

    async def transaccion() -> Infraccion:
        fila = await repo.infraccion(infraccion_id, bloquear=True)
        if not fila:
            raise no_encontrado("No se encontró la infracción.")
        if fila["controlador_id"] != controlador["id"]:
            raise sin_permiso(
                "Solo el controlador que la registró puede adjuntar la foto."
            )
        if fila["estado"] != "REGISTRADA" or fila["evidencia_ruta"]:
            raise ErrorDominio(
                409,
                "CONFLICTO",
                "La infracción ya tiene evidencia o no está registrada.",
            )
        nombre = f"{infraccion_id}.{extension}"
        carpeta.mkdir(parents=True, exist_ok=True)
        (carpeta / nombre).write_bytes(contenido)
        await repo.guardar_evidencia(infraccion_id, nombre)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=controlador["id"],
            accion="EVIDENCIA_ADJUNTADA",
            entidad="infracciones",
            entidad_id=infraccion_id,
            datos={"archivo": nombre, "bytes": len(contenido)},
        )
        return _infraccion(await repo.infraccion(infraccion_id), reloj.ahora())

    return await en_transaccion(sesion, transaccion)


async def archivo_evidencia(
    sesion: AsyncSession, infraccion_id: Any, expira: int, firma: str
) -> tuple[Path, str]:
    if expira < reloj.ahora().timestamp() or not firma_valida(
        f"{infraccion_id}:{expira}", firma
    ):
        raise sin_permiso("El enlace de la foto expiró o no es válido.")
    fila = await RepositorioFiscalizacion(sesion).infraccion(infraccion_id)
    ruta = Path(obtener_configuracion().ruta_evidencias) / (
        fila["evidencia_ruta"] if fila and fila["evidencia_ruta"] else ""
    )
    if not fila or not fila["evidencia_ruta"] or not ruta.is_file():
        raise no_encontrado("La infracción no tiene foto de evidencia.")
    tipo = "image/png" if ruta.suffix == ".png" else "image/jpeg"
    return ruta, tipo
