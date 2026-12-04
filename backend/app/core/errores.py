"""Sobre único de errores `{"error": {codigo, mensaje, detalle, trace_id}}`.

Ver docs/CONVENCIONES.md §6 y `components.schemas.Error` en docs/openapi.yaml.
"""

import logging
import uuid

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.core.logs import trace_id_actual

logger = logging.getLogger(__name__)

# Códigos HTTP genéricos → código del catálogo cerrado de CONVENCIONES.md.
CODIGOS_POR_ESTADO: dict[int, str] = {
    400: "VALIDACION_INVALIDA",
    401: "NO_AUTENTICADO",
    403: "SIN_PERMISO",
    404: "NO_ENCONTRADO",
    405: "NO_ENCONTRADO",
    409: "CONFLICTO",
    422: "VALIDACION_INVALIDA",
    429: "DEMASIADAS_SOLICITUDES",
}

MENSAJES_POR_CODIGO: dict[str, str] = {
    "VALIDACION_INVALIDA": "La solicitud es inválida.",
    "NO_AUTENTICADO": "Debes iniciar sesión.",
    "SIN_PERMISO": "No tienes permiso para esta acción.",
    "NO_ENCONTRADO": "El recurso no existe.",
    "CONFLICTO": "La operación entra en conflicto con el estado actual.",
    "DEMASIADAS_SOLICITUDES": "Demasiadas solicitudes; intenta más tarde.",
}


class ErrorDominio(Exception):
    """Regla de negocio incumplida; el manejador central la traduce a HTTP."""

    def __init__(
        self, estado: int, codigo: str, mensaje: str, detalle: dict | None = None
    ) -> None:
        super().__init__(mensaje)
        self.estado = estado
        self.codigo = codigo
        self.mensaje = mensaje
        self.detalle = detalle or {}


def no_encontrado(mensaje: str, detalle: dict | None = None) -> ErrorDominio:
    return ErrorDominio(404, "NO_ENCONTRADO", mensaje, detalle)


def sin_permiso(mensaje: str, detalle: dict | None = None) -> ErrorDominio:
    return ErrorDominio(403, "SIN_PERMISO", mensaje, detalle)


def validacion(mensaje: str, detalle: dict | None = None) -> ErrorDominio:
    return ErrorDominio(422, "VALIDACION_INVALIDA", mensaje, detalle)


def nuevo_trace_id() -> str:
    return uuid.uuid4().hex[:16]


def respuesta_error(
    estado: int, codigo: str, mensaje: str, detalle: dict | None = None
) -> JSONResponse:
    cuerpo: dict = {
        "codigo": codigo,
        "mensaje": mensaje,
        "detalle": detalle or {},
        "trace_id": trace_id_actual.get() or nuevo_trace_id(),
    }
    return JSONResponse(status_code=estado, content={"error": cuerpo})


def registrar_manejadores(app: FastAPI) -> None:
    @app.middleware("http")
    async def asignar_trace_id(request: Request, call_next):
        token = trace_id_actual.set(nuevo_trace_id())
        try:
            return await call_next(request)
        finally:
            trace_id_actual.reset(token)

    @app.exception_handler(ErrorDominio)
    async def dominio(_: Request, exc: ErrorDominio) -> JSONResponse:
        return respuesta_error(exc.estado, exc.codigo, exc.mensaje, exc.detalle)

    @app.exception_handler(StarletteHTTPException)
    async def http_error(_: Request, exc: StarletteHTTPException) -> JSONResponse:
        codigo = CODIGOS_POR_ESTADO.get(exc.status_code, "ERROR_INTERNO")
        mensaje = MENSAJES_POR_CODIGO.get(codigo, "Ocurrió un error inesperado.")
        return respuesta_error(exc.status_code, codigo, mensaje)

    @app.exception_handler(RequestValidationError)
    async def validacion_pydantic(
        _: Request, exc: RequestValidationError
    ) -> JSONResponse:
        # CONVENCIONES.md §6: 400 si el cuerpo no es JSON válido; 422 si los
        # campos no cumplen el contrato.
        errores = exc.errors()
        if any(e.get("type") == "json_invalid" for e in errores):
            return respuesta_error(
                400, "VALIDACION_INVALIDA", "El cuerpo no es un JSON válido."
            )
        campos = [
            ".".join(str(p) for p in e["loc"] if p not in ("body", "query", "path"))
            for e in errores
        ]
        primero = errores[0]
        mensaje = str(primero.get("ctx", {}).get("error") or "") or (
            "La solicitud tiene campos inválidos."
        )
        return respuesta_error(
            422,
            "VALIDACION_INVALIDA",
            mensaje,
            {"campos": campos},
        )

    @app.exception_handler(Exception)
    async def no_controlado(_: Request, exc: Exception) -> JSONResponse:
        logger.exception("Error no controlado")
        return respuesta_error(500, "ERROR_INTERNO", "Ocurrió un error inesperado.")
