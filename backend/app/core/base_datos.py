"""Motor, sesiones async de SQLAlchemy y transacciones con reintento."""

import asyncio
import random
from collections.abc import AsyncIterator, Awaitable, Callable
from functools import lru_cache
from typing import TypeVar

from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)

from app.core.config import obtener_configuracion

T = TypeVar("T")

# Fallos que se resuelven repitiendo la transacción completa: conflicto de
# serialización, deadlock y choques de unicidad propios de peticiones
# concurrentes con la misma Idempotency-Key.
ESTADOS_REINTENTABLES = {"40001", "40P01"}
RESTRICCIONES_REINTENTABLES = {
    "claves_idempotencia_pkey",
    "sesiones_parqueo_idempotency_key_key",
}


class ReintentarTransaccion(Exception):
    """La operación detectó una carrera y pide repetir la transacción."""


@lru_cache
def obtener_motor() -> AsyncEngine:
    return create_async_engine(obtener_configuracion().database_url, pool_pre_ping=True)


@lru_cache
def obtener_fabrica() -> async_sessionmaker[AsyncSession]:
    return async_sessionmaker(obtener_motor(), expire_on_commit=False)


async def obtener_sesion() -> AsyncIterator[AsyncSession]:
    async with obtener_fabrica()() as sesion:
        yield sesion


def info_error(error: DBAPIError) -> tuple[str | None, str | None]:
    """(`sqlstate`, nombre de la restricción) de un error de PostgreSQL."""
    original = getattr(error, "orig", None)
    sqlstate = getattr(original, "sqlstate", None) or getattr(original, "pgcode", None)
    causa = getattr(original, "__cause__", None)
    restriccion = getattr(causa, "constraint_name", None)
    return sqlstate, restriccion


async def en_transaccion(
    sesion: AsyncSession,
    operacion: Callable[[], Awaitable[T]],
    *,
    serializable: bool = False,
    intentos: int = 6,
) -> T:
    """Ejecuta `operacion` en una transacción y la repite si choca con otra."""
    if sesion.in_transaction():
        # Cierra la transacción implícita de lecturas previas (p. ej. cargar el
        # usuario del token) para abrir una nueva con el aislamiento pedido.
        await sesion.commit()
    for intento in range(1, intentos + 1):
        try:
            async with sesion.begin():
                if serializable:
                    await sesion.connection(
                        execution_options={"isolation_level": "SERIALIZABLE"}
                    )
                return await operacion()
        except ReintentarTransaccion:
            if intento == intentos:
                raise
        except DBAPIError as error:
            sqlstate, restriccion = info_error(error)
            reintentable = sqlstate in ESTADOS_REINTENTABLES or (
                sqlstate == "23505" and restriccion in RESTRICCIONES_REINTENTABLES
            )
            if not reintentable or intento == intentos:
                raise
        # Espera breve y aleatoria para que las transacciones en choque no
        # vuelvan a coincidir.
        await asyncio.sleep(random.uniform(0, 0.02 * intento))
    raise RuntimeError("inalcanzable")
