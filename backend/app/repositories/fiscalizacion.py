"""Tablas `verificaciones`, `turnos_controlador` e `infracciones`."""

from datetime import datetime
from typing import Any

from app.repositories.base import RepositorioBase

SELECT_INFRACCION = """
SELECT i.id, i.sesion_id, i.vehiculo_id, v.placa, i.controlador_id,
       i.minutos_excedidos, i.monto_centavos, i.cepo, i.grua,
       i.estado::text AS estado, i.observacion, i.evidencia_ruta, i.creada_en
FROM infracciones i JOIN vehiculos v ON v.id = i.vehiculo_id
"""


def _filtro_cursor(alias: str, cursor: tuple[datetime, str] | None) -> tuple[str, dict]:
    if not cursor:
        return "", {}
    return (
        f" AND ({alias}.creada_en, {alias}.id) < (:c_en, CAST(:c_id AS UUID))",
        {"c_en": cursor[0], "c_id": cursor[1]},
    )


class RepositorioFiscalizacion(RepositorioBase):
    # --- Verificaciones -----------------------------------------------------
    async def registrar_verificacion(
        self,
        *,
        controlador_id: Any,
        vehiculo_id: Any,
        sesion_id: Any,
        metodo: str,
        estado_fiscal: str,
        ahora: datetime,
    ) -> None:
        await self._ejecutar(
            """
            INSERT INTO verificaciones
                (controlador_id, vehiculo_id, sesion_id, metodo, estado_fiscal,
                 creada_en)
            VALUES (:c, :v, :s, CAST(:m AS metodo_consulta),
                    CAST(:e AS estado_fiscal), :ahora)
            """,
            c=controlador_id,
            v=vehiculo_id,
            s=sesion_id,
            m=metodo,
            e=estado_fiscal,
            ahora=ahora,
        )

    async def turno_vigente(self, controlador_id: Any, ahora: datetime):
        return await self._uno(
            """
            SELECT t.id, z.codigo AS zona_codigo, z.nombre AS zona_nombre,
                   t.inicio_en, t.fin_en
            FROM turnos_controlador t JOIN zonas z ON z.id = t.zona_id
            WHERE t.controlador_id = :c AND t.inicio_en <= :ahora AND t.fin_en > :ahora
            """,
            c=controlador_id,
            ahora=ahora,
        )

    async def crear_turno(
        self,
        controlador_id: Any,
        zona_codigo: str,
        inicio_en: datetime,
        fin_en: datetime,
    ):
        return await self._uno(
            """
            INSERT INTO turnos_controlador (controlador_id, zona_id, inicio_en, fin_en)
            SELECT :c, z.id, :inicio, :fin FROM zonas z WHERE z.codigo = :zona
            RETURNING id
            """,
            c=controlador_id,
            zona=zona_codigo,
            inicio=inicio_en,
            fin=fin_en,
        )

    async def conteo_por_estado(
        self, controlador_id: Any, desde: datetime, hasta: datetime
    ) -> dict[str, int]:
        filas = await self._todos(
            """
            SELECT estado_fiscal::text AS estado, count(*) AS total
            FROM verificaciones
            WHERE controlador_id = :c AND creada_en >= :desde AND creada_en <= :hasta
            GROUP BY estado_fiscal
            """,
            c=controlador_id,
            desde=desde,
            hasta=hasta,
        )
        return {f["estado"]: f["total"] for f in filas}

    async def verificaciones(
        self, controlador_id: Any, limite: int, cursor: tuple[datetime, str] | None
    ):
        filtro, params = _filtro_cursor("x", cursor)
        return await self._todos(
            f"""
            SELECT x.id, x.vehiculo_id, v.placa, x.metodo::text AS metodo,
                   x.estado_fiscal::text AS estado_fiscal, t.nombre AS tramo_nombre,
                   x.creada_en
            FROM verificaciones x
            JOIN vehiculos v ON v.id = x.vehiculo_id
            LEFT JOIN sesiones_parqueo s ON s.id = x.sesion_id
            LEFT JOIN tramos t ON t.id = s.tramo_id
            WHERE x.controlador_id = :c{filtro}
            ORDER BY x.creada_en DESC, x.id DESC LIMIT :limite
            """,
            c=controlador_id,
            limite=limite,
            **params,
        )

    # --- Infracciones -------------------------------------------------------
    async def infraccion_vigente_de_sesion(self, sesion_id: Any):
        return await self._uno(
            """SELECT id FROM infracciones
               WHERE sesion_id = :s AND estado <> 'ANULADA' LIMIT 1""",
            s=sesion_id,
        )

    async def crear_infraccion(self, datos: dict) -> Any:
        fila = await self._uno(
            """
            INSERT INTO infracciones
                (sesion_id, vehiculo_id, controlador_id, minutos_excedidos,
                 monto_centavos, cepo, grua, observacion, creada_en)
            VALUES (:sesion_id, :vehiculo_id, :controlador_id, :minutos_excedidos,
                    :monto_centavos, :cepo, :grua, :observacion, :ahora)
            RETURNING id
            """,
            **datos,
        )
        return fila["id"]

    async def infraccion(self, infraccion_id: Any, *, bloquear: bool = False):
        sufijo = " FOR UPDATE OF i" if bloquear else ""
        return await self._uno(
            SELECT_INFRACCION + " WHERE i.id = :id" + sufijo, id=infraccion_id
        )

    async def infracciones(
        self, controlador_id: Any, limite: int, cursor: tuple[datetime, str] | None
    ):
        filtro, params = _filtro_cursor("i", cursor)
        return await self._todos(
            SELECT_INFRACCION
            + f""" WHERE i.controlador_id = :c{filtro}
                   ORDER BY i.creada_en DESC, i.id DESC LIMIT :limite""",
            c=controlador_id,
            limite=limite,
            **params,
        )

    async def guardar_evidencia(self, infraccion_id: Any, ruta: str) -> None:
        await self._ejecutar(
            "UPDATE infracciones SET evidencia_ruta = :r WHERE id = :id",
            r=ruta,
            id=infraccion_id,
        )
