"""Motor y sesiones async de SQLAlchemy (solo los usan los repositorios)."""

from collections.abc import AsyncIterator
from functools import lru_cache

from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)

from app.core.config import obtener_configuracion


@lru_cache
def obtener_motor() -> AsyncEngine:
    return create_async_engine(obtener_configuracion().database_url, pool_pre_ping=True)


async def obtener_sesion() -> AsyncIterator[AsyncSession]:
    fabrica = async_sessionmaker(obtener_motor(), expire_on_commit=False)
    async with fabrica() as sesion:
        yield sesion
