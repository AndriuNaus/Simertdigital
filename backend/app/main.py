"""Punto de entrada de la API. Las rutas cuelgan de `/v1` (servers de openapi)."""

from fastapi import FastAPI

from app.api import (
    auth,
    billetera,
    catalogo,
    fiscalizacion,
    infracciones,
    parqueos,
    sistema,
    vehiculos,
)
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
    for router in (
        auth.router,
        vehiculos.router,
        billetera.router,
        parqueos.router,
        fiscalizacion.router,
        fiscalizacion.router_evidencias,
        infracciones.router,
        infracciones.router_admin,
        catalogo.router,
        sistema.router,
    ):
        app.include_router(router, prefix=PREFIJO)
    return app


app = crear_app()
