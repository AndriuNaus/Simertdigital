"""Casos de uso del tag `Fiscalización` (RF-04, ADR-0012)."""

from datetime import datetime, timedelta
from pathlib import Path
from typing import Any
from urllib.parse import urlencode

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
from app.schemas.comunes import EVIDENCIAS_OBLIGATORIAS
from app.schemas.fiscalizacion import (
    ConsultaFiscal,
    ConteoPorEstado,
    EvidenciaInfraccion,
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

ZONA_LOCAL = fiscal.ZONA_LOCAL
VIGENCIA_URL_EVIDENCIA = timedelta(minutes=15)
MAXIMO_EVIDENCIA_BYTES = 5 * 1024 * 1024
FIRMAS_IMAGEN = {
    "image/jpeg": (b"\xff\xd8\xff", "jpg"),
    "image/png": (b"\x89PNG", "png"),
}


# --- Evidencia ----------------------------------------------------------------
def _texto_firmado(infraccion_id: Any, tipo: str | None, expira: int) -> str:
    # Sin `tipo` se conserva la firma de v1.2.0 (foto del incumplimiento).
    if tipo is None:
        return f"{infraccion_id}:{expira}"
    return f"{infraccion_id}:{tipo}:{expira}"


def url_evidencia(infraccion_id: Any, ahora: datetime, tipo: str | None = None) -> str:
    expira = int((ahora + VIGENCIA_URL_EVIDENCIA).timestamp())
    parametros = {"tipo": tipo} if tipo else {}
    parametros |= {
        "expira": expira,
        "firma": firmar(_texto_firmado(infraccion_id, tipo, expira)),
    }
    base = obtener_configuracion().url_publica.rstrip("/")
    return f"{base}/v1/evidencias/{infraccion_id}?{urlencode(parametros)}"


def _infraccion(
    fila, ahora: datetime, evidencias: list | None = None, *, publica: bool = False
) -> Infraccion:
    """Fila → esquema. `publica` oculta fotos y observación (consulta por placa
    de alguien que no es el propietario, Art. 11)."""
    omitir = {"evidencia_url", "evidencias", "evidencia_completa", "plazo_vigente"}
    datos = {k: fila[k] for k in Infraccion.model_fields if k not in omitir}
    propias = [e for e in (evidencias or []) if e["infraccion_id"] == fila["id"]]
    tipos = {e["tipo"] for e in propias}
    datos["evidencia_completa"] = all(t in tipos for t in EVIDENCIAS_OBLIGATORIAS)
    datos["plazo_vigente"] = (
        fila["estado"] in ("REGISTRADA", "IMPUGNADA") and ahora < fila["vence_plazo_en"]
    )
    if publica:
        datos["observacion"] = None
    else:
        if fila["evidencia_ruta"]:
            datos["evidencia_url"] = url_evidencia(fila["id"], ahora)
        datos["evidencias"] = [
            EvidenciaInfraccion(
                tipo=e["tipo"],
                url=url_evidencia(fila["id"], ahora, e["tipo"]),
                creada_en=e["creada_en"],
            )
            for e in propias
        ]
    return Infraccion(**datos)


async def a_infracciones(
    repo: RepositorioFiscalizacion, filas: list, ahora: datetime, publica=None
) -> list[Infraccion]:
    """Convierte varias filas con una sola consulta de evidencias.

    `publica(fila) -> bool` decide fila por fila si se ocultan los detalles.
    """
    evidencias = await repo.evidencias([f["id"] for f in filas])
    return [
        _infraccion(f, ahora, evidencias, publica=bool(publica and publica(f)))
        for f in filas
    ]


async def una_infraccion(
    repo: RepositorioFiscalizacion, infraccion_id: Any, ahora: datetime
) -> Infraccion:
    return (await a_infracciones(repo, [await repo.infraccion(infraccion_id)], ahora))[
        0
    ]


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
    repo = RepositorioFiscalizacion(sesion)
    filas = await repo.infracciones(
        controlador["id"], limite, decodificar_cursor(cursor)
    )
    return PaginaInfracciones(
        items=await a_infracciones(repo, filas, reloj.ahora()),
        siguiente_cursor=siguiente_cursor(filas, limite, "creada_en"),
    )


async def _sancion_por_exceso(parqueo: RepositorioParqueo, datos, ahora):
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
    return fila, sancion


async def _sancion_sin_registro(sesion: AsyncSession, repo, datos, ahora):
    """Art. 6 y 19: ocupar el espacio sin registrar la ocupación."""
    vehiculo = await RepositorioVehiculos(sesion).por_placa(datos.placa)
    if vehiculo:
        hoy = ahora.astimezone(ZONA_LOCAL).date()
        exoneracion = fiscal.exoneracion_vigente(
            vehiculo["exoneracion"], vehiculo["exoneracion_vigente_hasta"], hoy
        )
        if exoneracion == "DISCAPACIDAD":
            # Art. 8: el salvoconducto visible surte el mismo efecto que el registro.
            raise ErrorDominio(
                422,
                "VEHICULO_EXONERADO",
                f"El vehículo {datos.placa} tiene salvoconducto vigente.",
                {"placa": datos.placa, "exoneracion": exoneracion},
            )
        activa = await RepositorioParqueo(sesion).activa_del_vehiculo(vehiculo["id"])
        if activa:
            raise validacion(
                "El vehículo tiene una sesión activa: usa EXCESO_TIEMPO.",
                {"sesion_id": str(activa["id"])},
            )
    desde = ahora.astimezone(ZONA_LOCAL).replace(
        hour=0, minute=0, second=0, microsecond=0
    )
    existente = await repo.sin_registro_desde(datos.placa, desde)
    if existente:
        raise ErrorDominio(
            409,
            "INFRACCION_DUPLICADA",
            "La placa ya tiene una boleta por no registrar la ocupación hoy.",
            {"infraccion_id": str(existente["id"])},
        )
    return vehiculo


async def registrar_infraccion(
    sesion: AsyncSession, controlador, datos: InfraccionCrear
) -> Infraccion:
    repo = RepositorioFiscalizacion(sesion)
    parqueo = RepositorioParqueo(sesion)

    async def transaccion() -> Infraccion:
        ahora = reloj.ahora()
        if datos.motivo == "EXCESO_TIEMPO":
            fila, sancion = await _sancion_por_exceso(parqueo, datos, ahora)
            existente = await repo.infraccion_vigente_de_sesion(datos.sesion_id)
            if existente:
                raise ErrorDominio(
                    409,
                    "INFRACCION_DUPLICADA",
                    "La sesión ya tiene una infracción registrada.",
                    {"infraccion_id": str(existente["id"])},
                )
            valores = {
                "sesion_id": datos.sesion_id,
                "vehiculo_id": fila["vehiculo_id"],
                "placa": fila["placa"],
                "minutos_excedidos": sancion.minutos_excedidos,
                "monto_centavos": sancion.monto_centavos,
                "cepo": sancion.cepo,
                "grua": sancion.grua,
            }
        else:
            vehiculo = await _sancion_sin_registro(sesion, repo, datos, ahora)
            valores = {
                "sesion_id": None,
                "vehiculo_id": vehiculo["id"] if vehiculo else None,
                "placa": datos.placa,
                "minutos_excedidos": 0,
                "monto_centavos": obtener_configuracion().multa_sin_registro_centavos,
                "cepo": False,
                "grua": False,
            }
        infraccion_id = await repo.crear_infraccion(
            {
                **valores,
                "motivo": datos.motivo,
                "controlador_id": controlador["id"],
                "observacion": datos.observacion,
                "vence_plazo_en": fiscal.fin_de_plazo(ahora),
                "ahora": ahora,
            }
        )
        await RepositorioAuditoria(sesion).registrar(
            actor_id=controlador["id"],
            accion="INFRACCION_REGISTRADA",
            entidad="infracciones",
            entidad_id=infraccion_id,
            datos={
                "motivo": datos.motivo,
                "sesion_id": valores["sesion_id"],
                "placa": valores["placa"],
                "monto_centavos": valores["monto_centavos"],
            },
        )
        return await una_infraccion(repo, infraccion_id, ahora)

    infraccion = await en_transaccion(sesion, transaccion)
    await avisar_infraccion(infraccion)
    return infraccion


async def avisar_infraccion(infraccion: Infraccion) -> None:
    """Art. 17: aviso por correo a la Administración SIMERT y a la Comisaría."""
    from app.services.correo import enviar_aviso_infraccion

    await enviar_aviso_infraccion(infraccion)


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
    tipo_archivo: str | None,
    tipo: str = "INCUMPLIMIENTO",
) -> Infraccion:
    """Art. 14: una foto por cada tipo (incumplimiento, vehículo, boleta fijada)."""
    extension = validar_foto(contenido, tipo_archivo)
    repo = RepositorioFiscalizacion(sesion)
    carpeta = Path(obtener_configuracion().ruta_evidencias)

    async def transaccion() -> Infraccion:
        ahora = reloj.ahora()
        fila = await repo.infraccion(infraccion_id, bloquear=True)
        if not fila:
            raise no_encontrado("No se encontró la infracción.")
        if fila["controlador_id"] != controlador["id"]:
            raise sin_permiso(
                "Solo el controlador que la registró puede adjuntar la foto."
            )
        if fila["estado"] != "REGISTRADA" or await repo.evidencia(infraccion_id, tipo):
            raise ErrorDominio(
                409,
                "CONFLICTO",
                "La infracción ya tiene esa foto o no está registrada.",
                {"tipo": tipo},
            )
        nombre = (
            f"{infraccion_id}.{extension}"
            if tipo == "INCUMPLIMIENTO"
            else f"{infraccion_id}-{tipo.lower()}.{extension}"
        )
        carpeta.mkdir(parents=True, exist_ok=True)
        (carpeta / nombre).write_bytes(contenido)
        await repo.guardar_evidencia(infraccion_id, tipo, nombre, ahora)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=controlador["id"],
            accion="EVIDENCIA_ADJUNTADA",
            entidad="infracciones",
            entidad_id=infraccion_id,
            datos={"archivo": nombre, "tipo": tipo, "bytes": len(contenido)},
        )
        return await una_infraccion(repo, infraccion_id, ahora)

    return await en_transaccion(sesion, transaccion)


async def archivo_evidencia(
    sesion: AsyncSession,
    infraccion_id: Any,
    expira: int,
    firma: str,
    tipo: str | None = None,
) -> tuple[Path, str]:
    if expira < reloj.ahora().timestamp() or not firma_valida(
        _texto_firmado(infraccion_id, tipo, expira), firma
    ):
        raise sin_permiso("El enlace de la foto expiró o no es válido.")
    fila = await RepositorioFiscalizacion(sesion).evidencia(
        infraccion_id, tipo or "INCUMPLIMIENTO"
    )
    ruta = Path(obtener_configuracion().ruta_evidencias) / (
        fila["ruta"] if fila else ""
    )
    if not fila or not ruta.is_file():
        raise no_encontrado("La infracción no tiene esa foto de evidencia.")
    tipo_mime = "image/png" if ruta.suffix == ".png" else "image/jpeg"
    return ruta, tipo_mime
