"""Punto de entrada de la API. Las rutas cuelgan de `/v1` (servers de openapi)."""

from fastapi import FastAPI

from app.api import sistema
from app.core.config import obtener_configuracion
from app.core.errores import registrar_manejadores
from app.core.logs import configurar_logs

PREFIJO = "/v1"


def crear_app() -> FastAPI:
    configuracion = obtener_configuracion()
    configurar_logs(configuracion.nivel_log)
    app = FastAPI(
        title="SIMERT Digital con NFC — API REST",
        version=configuracion.version_servicio,
        docs_url=f"{PREFIJO}/docs",
        openapi_url=f"{PREFIJO}/openapi.json",
    )
    registrar_manejadores(app)
    app.include_router(sistema.router, prefix=PREFIJO)
    return app


app = crear_app()
