"""Tabla `claves_idempotencia` (CONVENCIONES.md §8, ADR-0005)."""

import json
from datetime import datetime
from typing import Any

from app.repositories.base import RepositorioBase


class RepositorioIdempotencia(RepositorioBase):
    async def obtener(self, endpoint: str, clave: Any, ahora: datetime):
        return await self._uno(
            """SELECT huella_solicitud, codigo_estado, respuesta
               FROM claves_idempotencia
               WHERE endpoint = :e AND clave = :c AND expira_en > :ahora""",
            e=endpoint,
            c=clave,
            ahora=ahora,
        )

    async def guardar(
        self,
        *,
        endpoint: str,
        clave: Any,
        huella: str,
        codigo_estado: int,
        respuesta: dict,
        ahora: datetime,
        expira_en: datetime,
    ) -> bool:
        """`False` si otra petición guardó la misma clave primero."""
        # Una clave vencida (> 24 h) se puede reutilizar: se reemplaza.
        filas = await self._ejecutar(
            """
            INSERT INTO claves_idempotencia
                (endpoint, clave, huella_solicitud, codigo_estado, respuesta,
                 creada_en, expira_en)
            VALUES (:e, :c, :h, :codigo, CAST(:r AS JSONB), :ahora, :expira)
            ON CONFLICT (endpoint, clave) DO UPDATE
              SET huella_solicitud = EXCLUDED.huella_solicitud,
                  codigo_estado = EXCLUDED.codigo_estado,
                  respuesta = EXCLUDED.respuesta,
                  creada_en = EXCLUDED.creada_en,
                  expira_en = EXCLUDED.expira_en
              WHERE claves_idempotencia.expira_en <= EXCLUDED.creada_en
            """,
            e=endpoint,
            c=clave,
            h=huella,
            codigo=codigo_estado,
            r=json.dumps(respuesta),
            ahora=ahora,
            expira=expira_en,
        )
        return filas == 1
