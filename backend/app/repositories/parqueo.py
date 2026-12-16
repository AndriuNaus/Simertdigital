"""Tablas `sesiones_parqueo` y `tramos` (geocerca PostGIS, ADR-0003)."""

from datetime import datetime
from typing import Any

from app.repositories.base import RepositorioBase

SELECT_SESION = """
SELECT s.id, s.vehiculo_id, v.placa, v.usuario_id, s.tramo_id,
       t.nombre AS tramo_nombre, z.codigo AS zona_codigo, s.estado::text AS estado,
       s.inicio_en, s.vence_en, s.fin_en, s.tarifa_hora_centavos,
       s.tarifa_bloque_centavos, s.exoneracion::text AS exoneracion,
       s.bloque_minutos, s.maximo_minutos, s.monto_reservado_centavos,
       s.monto_cobrado_centavos, s.reembolso_centavos
FROM sesiones_parqueo s
JOIN vehiculos v ON v.id = s.vehiculo_id
JOIN tramos t ON t.id = s.tramo_id
JOIN zonas z ON z.id = t.zona_id
"""


class RepositorioParqueo(RepositorioBase):
    async def tramo_mas_cercano(self, latitud: float, longitud: float):
        """Tramo más cercano al punto, con su zona y la distancia en metros."""
        return await self._uno(
            """
            WITH punto AS (
              SELECT ST_SetSRID(ST_MakePoint(:lon, :lat), 4326)::geography AS g
            )
            SELECT t.id, t.nombre, z.codigo AS zona_codigo,
                   z.tarifa_hora_centavos, z.tarifa_bloque_centavos,
                   z.bloque_minutos, z.maximo_minutos,
                   ST_Distance(t.geom::geography, punto.g) AS distancia_m
            FROM tramos t JOIN zonas z ON z.id = t.zona_id, punto
            ORDER BY t.geom::geography <-> punto.g
            LIMIT 1
            """,
            lat=latitud,
            lon=longitud,
        )

    async def obtener(self, sesion_id: Any, *, bloquear: bool = False):
        sufijo = " FOR UPDATE OF s" if bloquear else ""
        return await self._uno(
            SELECT_SESION + " WHERE s.id = :id" + sufijo, id=sesion_id
        )

    async def activa_del_vehiculo(self, vehiculo_id: Any):
        return await self._uno(
            SELECT_SESION + " WHERE s.vehiculo_id = :v AND s.estado = 'ACTIVA'",
            v=vehiculo_id,
        )

    async def activa_del_usuario(self, usuario_id: Any, vehiculo_id: Any = None):
        filtro = " AND s.vehiculo_id = :v" if vehiculo_id else ""
        return await self._uno(
            SELECT_SESION
            + " WHERE v.usuario_id = :u AND s.estado = 'ACTIVA'"
            + filtro
            + " ORDER BY s.inicio_en DESC LIMIT 1",
            u=usuario_id,
            v=vehiculo_id,
        )

    async def crear(self, datos: dict) -> Any:
        fila = await self._uno(
            """
            INSERT INTO sesiones_parqueo
                (vehiculo_id, tramo_id, inicio_en, vence_en, tarifa_hora_centavos,
                 tarifa_bloque_centavos, bloque_minutos, maximo_minutos,
                 monto_reservado_centavos, exoneracion, latitud, longitud,
                 idempotency_key, creada_en)
            VALUES (:vehiculo_id, :tramo_id, :inicio_en, :vence_en,
                    :tarifa_hora_centavos, :tarifa_bloque_centavos, :bloque_minutos,
                    :maximo_minutos, :monto_reservado_centavos,
                    CAST(:exoneracion AS exoneracion_tipo), :latitud, :longitud,
                    :idempotency_key, :inicio_en)
            RETURNING id
            """,
            **datos,
        )
        return fila["id"]

    async def finalizar(
        self, sesion_id: Any, fin_en: datetime, cobrado: int, reembolso: int
    ) -> None:
        await self._ejecutar(
            """UPDATE sesiones_parqueo
               SET estado = 'FINALIZADA', fin_en = :fin, monto_cobrado_centavos = :c,
                   reembolso_centavos = :r
               WHERE id = :id""",
            id=sesion_id,
            fin=fin_en,
            c=cobrado,
            r=reembolso,
        )
