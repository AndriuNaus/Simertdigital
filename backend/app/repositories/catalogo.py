"""Tablas `zonas` y `tramos` (lectura pública)."""

from app.repositories.base import RepositorioBase


class RepositorioCatalogo(RepositorioBase):
    async def zonas(self):
        return await self._todos(
            """SELECT id, codigo, nombre, tarifa_hora_centavos,
                      tarifa_bloque_centavos, bloque_minutos, maximo_minutos,
                      gracia_minutos
               FROM zonas ORDER BY codigo"""
        )

    async def existe_zona(self, codigo: str) -> bool:
        return (
            await self._uno("SELECT 1 FROM zonas WHERE codigo = :c", c=codigo)
            is not None
        )

    async def tramos_de_zona(self, codigo: str):
        return await self._todos(
            """
            SELECT t.id, z.codigo AS zona_codigo, t.nombre, t.desde_calle,
                   t.hasta_calle, t.capacidad_cajones, t.longitud_m,
                   ST_AsGeoJSON(t.geom)::json AS geom,
                   ST_AsGeoJSON(t.geocerca)::json AS geocerca
            FROM tramos t JOIN zonas z ON z.id = t.zona_id
            WHERE z.codigo = :c
            ORDER BY t.nombre
            """,
            c=codigo,
        )
