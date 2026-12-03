"""Consultas de diagnóstico (única capa con SQL)."""

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


class RepositorioSistema:
    def __init__(self, sesion: AsyncSession) -> None:
        self._sesion = sesion

    async def base_datos_disponible(self) -> bool:
        """`True` si PostgreSQL responde y tiene PostGIS instalado."""
        resultado = await self._sesion.execute(text("SELECT postgis_version()"))
        return resultado.scalar_one() is not None
