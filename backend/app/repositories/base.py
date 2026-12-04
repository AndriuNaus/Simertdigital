"""Utilidades comunes de los repositorios (única capa con SQL)."""

from collections.abc import Mapping
from typing import Any

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


class RepositorioBase:
    def __init__(self, sesion: AsyncSession) -> None:
        self._sesion = sesion

    async def _uno(self, sql: str, **params: Any) -> Mapping[str, Any] | None:
        resultado = await self._sesion.execute(text(sql), params)
        return resultado.mappings().first()

    async def _todos(self, sql: str, **params: Any) -> list[Mapping[str, Any]]:
        resultado = await self._sesion.execute(text(sql), params)
        return list(resultado.mappings().all())

    async def _ejecutar(self, sql: str, **params: Any) -> int:
        resultado = await self._sesion.execute(text(sql), params)
        return resultado.rowcount
