"""Configuración leída del entorno (`.env` en local, nunca en el repositorio)."""

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict

# Dominios de correo de los bancos verificados (AGENTS.md §2.3). Se pueden
# reemplazar con la variable REMITENTES_AUTORIZADOS (JSON).
REMITENTES_POR_DEFECTO: dict[str, list[str]] = {
    "BANCO_DE_LOJA": ["bancodeloja.fin.ec"],
    "PICHINCHA": ["pichincha.com"],
    "GUAYAQUIL": ["bancoguayaquil.com"],
}


class Configuracion(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+asyncpg://simert:simert@localhost:5432/simert"
    version_servicio: str = "0.2.0"
    nivel_log: str = "INFO"
    entorno: str = "desarrollo"

    # JWT (docs/CONVENCIONES.md §9)
    jwt_secreto: str = "solo-para-desarrollo-cambiar-en-env"
    jwt_algoritmo: str = "HS256"
    access_minutos: int = 15
    refresh_dias: int = 7

    # URL pública de la API, para armar la URL firmada de la evidencia.
    url_publica: str = "http://localhost:8000"
    ruta_evidencias: str = "/srv/evidencias"

    # Recuperación de contraseña (ADR-0011)
    url_recuperacion: str = "simert://recuperar?token="
    smtp_host: str | None = None
    smtp_puerto: int = 587
    smtp_usuario: str | None = None
    smtp_contrasena: str | None = None
    smtp_remitente: str = "no-responder@simert.loja.gob.ec"

    remitentes_autorizados: dict[str, list[str]] = REMITENTES_POR_DEFECTO


@lru_cache
def obtener_configuracion() -> Configuracion:
    return Configuracion()
