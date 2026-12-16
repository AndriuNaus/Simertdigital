"""Tablas `verificaciones`, `turnos_controlador` e `infracciones`."""

from datetime import datetime
from typing import Any

from app.repositories.base import RepositorioBase

SELECT_INFRACCION = """
SELECT i.id, i.numero_boleta, i.motivo::text AS motivo, i.sesion_id, i.vehiculo_id,
       i.placa, i.controlador_id, i.minutos_excedidos, i.monto_centavos, i.cepo,
       i.grua, i.estado::text AS estado, i.observacion, i.evidencia_ruta,
       i.vence_plazo_en, i.pagada_en, i.motivo_estado, i.creada_en,
       v.usuario_id AS propietario_id
FROM infracciones i LEFT JOIN vehiculos v ON v.id = i.vehiculo_id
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

    async def sin_registro_desde(self, placa: str, desde: datetime):
        """Boleta `SIN_REGISTRO` no anulada de la placa desde `desde`."""
        return await self._uno(
            """SELECT id FROM infracciones
               WHERE placa = :p AND motivo = 'SIN_REGISTRO'
                 AND estado <> 'ANULADA' AND creada_en >= :desde
               LIMIT 1""",
            p=placa,
            desde=desde,
        )

    async def crear_infraccion(self, datos: dict) -> Any:
        fila = await self._uno(
            """
            INSERT INTO infracciones
                (motivo, sesion_id, vehiculo_id, placa, controlador_id,
                 minutos_excedidos, monto_centavos, cepo, grua, observacion,
                 vence_plazo_en, creada_en)
            VALUES (CAST(:motivo AS infraccion_motivo), :sesion_id, :vehiculo_id,
                    :placa, :controlador_id, :minutos_excedidos, :monto_centavos,
                    :cepo, :grua, :observacion, :vence_plazo_en, :ahora)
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

    async def infracciones_por_placa(
        self, placa: str, limite: int, cursor: tuple[datetime, str] | None
    ):
        filtro, params = _filtro_cursor("i", cursor)
        return await self._todos(
            SELECT_INFRACCION
            + f""" WHERE i.placa = :p{filtro}
                   ORDER BY i.creada_en DESC, i.id DESC LIMIT :limite""",
            p=placa,
            limite=limite,
            **params,
        )

    # --- Evidencias (Art. 14) ---------------------------------------------
    async def evidencias(self, infraccion_ids: list[Any]):
        if not infraccion_ids:
            return []
        return await self._todos(
            """SELECT infraccion_id, tipo::text AS tipo, ruta, creada_en
               FROM evidencias_infraccion
               WHERE infraccion_id = ANY(:ids)
               ORDER BY creada_en""",
            ids=list(infraccion_ids),
        )

    async def evidencia(self, infraccion_id: Any, tipo: str):
        return await self._uno(
            """SELECT ruta FROM evidencias_infraccion
               WHERE infraccion_id = :id AND tipo = CAST(:tipo AS evidencia_tipo)""",
            id=infraccion_id,
            tipo=tipo,
        )

    async def guardar_evidencia(
        self, infraccion_id: Any, tipo: str, ruta: str, ahora: datetime
    ) -> bool:
        fila = await self._uno(
            """
            INSERT INTO evidencias_infraccion (infraccion_id, tipo, ruta, creada_en)
            VALUES (:id, CAST(:tipo AS evidencia_tipo), :ruta, :ahora)
            ON CONFLICT (infraccion_id, tipo) DO NOTHING
            RETURNING id
            """,
            id=infraccion_id,
            tipo=tipo,
            ruta=ruta,
            ahora=ahora,
        )
        if fila and tipo == "INCUMPLIMIENTO":
            # Compatibilidad con `evidencia_url` de v1.2.0.
            await self._ejecutar(
                "UPDATE infracciones SET evidencia_ruta = :r WHERE id = :id",
                r=ruta,
                id=infraccion_id,
            )
        return fila is not None

    # --- Estados (Art. 15-17) ---------------------------------------------
    async def cambiar_estado(
        self, infraccion_id: Any, estado: str, motivo: str | None, ahora: datetime
    ) -> None:
        await self._ejecutar(
            """UPDATE infracciones
               SET estado = CAST(:estado AS infraccion_estado),
                   motivo_estado = :motivo,
                   pagada_en = :pagada_en
               WHERE id = :id""",
            id=infraccion_id,
            estado=estado,
            motivo=motivo,
            pagada_en=ahora if estado == "PAGADA" else None,
        )
