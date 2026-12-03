"""Configuración leída del entorno (`.env` en local, nunca en el repositorio)."""

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Configuracion(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+asyncpg://simert:simert@localhost:5432/simert"
    version_servicio: str = "0.1.0"
    nivel_log: str = "INFO"


@lru_cache
def obtener_configuracion() -> Configuracion:
    return Configuracion()
