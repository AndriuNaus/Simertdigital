"""Caso de uso: estado del servicio (`GET /health`)."""

import logging
from datetime import UTC, datetime

from app.repositories.sistema import RepositorioSistema
from app.schemas.sistema import Salud

logger = logging.getLogger(__name__)


async def consultar_salud(repositorio: RepositorioSistema, version: str) -> Salud:
    try:
        base_ok = await repositorio.base_datos_disponible()
    except Exception:
        logger.warning("La base de datos no responde", exc_info=True)
        base_ok = False
    return Salud(
        estado="ok" if base_ok else "degradado",
        version=version,
        ahora=datetime.now(UTC).replace(microsecond=0),
        base_datos="ok" if base_ok else "error",
    )
