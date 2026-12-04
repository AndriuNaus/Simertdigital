"""Escritura en `auditoria` dentro de la transacción del caso de uso."""

import json
from typing import Any

from app.repositories.base import RepositorioBase


class RepositorioAuditoria(RepositorioBase):
    async def registrar(
        self,
        *,
        actor_id: Any,
        accion: str,
        entidad: str,
        entidad_id: Any,
        datos: dict | None = None,
    ) -> None:
        await self._ejecutar(
            """
            INSERT INTO auditoria (actor_id, accion, entidad, entidad_id, datos)
            VALUES (:actor_id, :accion, :entidad, :entidad_id,
                    CAST(:datos AS JSONB))
            """,
            actor_id=actor_id,
            accion=accion,
            entidad=entidad,
            entidad_id=str(entidad_id),
            datos=json.dumps(datos or {}, default=str),
        )
