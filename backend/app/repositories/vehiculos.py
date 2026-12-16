"""Tablas `vehiculos` y `nfc_tags`."""

from datetime import datetime
from typing import Any

from app.repositories.base import RepositorioBase

# Vehículo con su sticker activo (o el último revocado si no hay activo).
SELECT_VEHICULO = """
SELECT v.id, v.usuario_id, v.placa, v.marca, v.modelo, v.anio, v.color,
       v.creado_en, v.exoneracion::text AS exoneracion, v.salvoconducto_codigo,
       v.beneficiario, v.exoneracion_vigente_hasta,
       n.uid AS nfc_uid, n.codigo_impreso AS nfc_codigo_impreso,
       n.estado::text AS nfc_estado, n.vinculado_en AS nfc_vinculado_en,
       n.revocado_en AS nfc_revocado_en,
       n.motivo_revocacion AS nfc_motivo_revocacion
FROM vehiculos v
LEFT JOIN LATERAL (
  SELECT * FROM nfc_tags t
  WHERE t.vehiculo_id = v.id
  ORDER BY (t.estado = 'ACTIVO') DESC, t.vinculado_en DESC
  LIMIT 1
) n ON true
"""

COLUMNAS_NFC = """vehiculo_id, uid, codigo_impreso, estado::text AS estado,
                  vinculado_en, revocado_en, motivo_revocacion"""


class RepositorioVehiculos(RepositorioBase):
    async def listar_por_usuario(self, usuario_id: Any):
        return await self._todos(
            SELECT_VEHICULO + " WHERE v.usuario_id = :u ORDER BY v.creado_en, v.id",
            u=usuario_id,
        )

    async def obtener(self, vehiculo_id: Any):
        return await self._uno(SELECT_VEHICULO + " WHERE v.id = :id", id=vehiculo_id)

    async def por_placa(self, placa: str):
        return await self._uno(SELECT_VEHICULO + " WHERE v.placa = :p", p=placa)

    async def por_nfc_activo(
        self, *, uid: str | None = None, codigo_impreso: str | None = None
    ):
        if uid is not None:
            condicion, valor = "uid = :valor", uid
        else:
            condicion, valor = "codigo_impreso = :valor", codigo_impreso
        return await self._uno(
            SELECT_VEHICULO
            + f""" WHERE v.id = (SELECT vehiculo_id FROM nfc_tags
                                WHERE {condicion} AND estado = 'ACTIVO')""",
            valor=valor,
        )

    async def bloquear(self, vehiculo_id: Any):
        return await self._uno(
            """SELECT id, usuario_id, placa, exoneracion::text AS exoneracion,
                      exoneracion_vigente_hasta
               FROM vehiculos WHERE id = :id FOR UPDATE""",
            id=vehiculo_id,
        )

    async def crear(self, usuario_id: Any, datos: dict, ahora: datetime):
        fila = await self._uno(
            """
            INSERT INTO vehiculos (usuario_id, placa, marca, modelo, anio, color,
                                   creado_en)
            VALUES (:u, :placa, :marca, :modelo, :anio, :color, :ahora)
            ON CONFLICT (placa) DO NOTHING
            RETURNING id
            """,
            u=usuario_id,
            ahora=ahora,
            **datos,
        )
        return fila["id"] if fila else None

    async def nfc_activo_del_vehiculo(self, vehiculo_id: Any):
        return await self._uno(
            f"""SELECT id, {COLUMNAS_NFC} FROM nfc_tags
                WHERE vehiculo_id = :v AND estado = 'ACTIVO' FOR UPDATE""",
            v=vehiculo_id,
        )

    async def uid_o_codigo_usado(self, uid: str, codigo_impreso: str):
        """Tag activo con ese uid o código, o uid revocado (no reutilizable)."""
        return await self._uno(
            """
            SELECT vehiculo_id, uid, codigo_impreso, estado::text AS estado
            FROM nfc_tags
            WHERE uid = :uid
               OR (codigo_impreso = :codigo AND estado = 'ACTIVO')
            LIMIT 1
            """,
            uid=uid,
            codigo=codigo_impreso,
        )

    async def vincular_nfc(
        self, vehiculo_id: Any, uid: str, codigo_impreso: str, ahora: datetime
    ):
        return await self._uno(
            f"""
            INSERT INTO nfc_tags (vehiculo_id, uid, codigo_impreso, vinculado_en)
            VALUES (:v, :uid, :codigo, :ahora)
            RETURNING id, {COLUMNAS_NFC}
            """,
            v=vehiculo_id,
            uid=uid,
            codigo=codigo_impreso,
            ahora=ahora,
        )

    async def revocar_nfc(
        self, tag_id: Any, revocado_por: Any, motivo: str, ahora: datetime
    ):
        return await self._uno(
            f"""
            UPDATE nfc_tags
            SET estado = 'REVOCADO', revocado_en = :ahora, revocado_por = :por,
                motivo_revocacion = :motivo
            WHERE id = :id
            RETURNING id, {COLUMNAS_NFC}
            """,
            id=tag_id,
            por=revocado_por,
            motivo=motivo,
            ahora=ahora,
        )

    # --- Exoneraciones (Reglamento SIMERT, Art. 8-9, Disp. Gral. Quinta) ----
    async def asignar_exoneracion(self, vehiculo_id: Any, datos: dict) -> None:
        await self._ejecutar(
            """
            UPDATE vehiculos
            SET exoneracion = CAST(:tipo AS exoneracion_tipo),
                salvoconducto_codigo = :salvoconducto_codigo,
                beneficiario = :beneficiario,
                exoneracion_vigente_hasta = :vigente_hasta
            WHERE id = :id
            """,
            id=vehiculo_id,
            **datos,
        )

    async def quitar_exoneracion(self, vehiculo_id: Any) -> None:
        await self._ejecutar(
            """
            UPDATE vehiculos
            SET exoneracion = 'NINGUNA', salvoconducto_codigo = NULL,
                beneficiario = NULL, exoneracion_vigente_hasta = NULL
            WHERE id = :id
            """,
            id=vehiculo_id,
        )
