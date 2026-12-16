"""Tablas `billeteras`, `movimientos_billetera`, `ordenes_recarga` y
`comprobantes_bancarios`."""

from datetime import datetime
from typing import Any

from app.repositories.base import RepositorioBase

COLUMNAS_MOV = """id, tipo::text AS tipo, concepto::text AS concepto, monto_centavos,
                  saldo_resultante_centavos, referencia, creado_en"""
COLUMNAS_ORDEN = """id, usuario_id, codigo, monto_centavos, estado::text AS estado,
                    expira_en, creada_en, pagada_en"""


class RepositorioBilletera(RepositorioBase):
    # --- Billetera y libro mayor -------------------------------------------
    async def por_usuario(self, usuario_id: Any, *, bloquear: bool = False):
        sufijo = " FOR UPDATE" if bloquear else ""
        return await self._uno(
            "SELECT id, usuario_id, saldo_centavos, actualizado_en "
            "FROM billeteras WHERE usuario_id = :u" + sufijo,
            u=usuario_id,
        )

    async def aplicar_movimiento(
        self,
        billetera: dict,
        *,
        tipo: str,
        concepto: str,
        monto_centavos: int,
        referencia: str | None,
        ahora: datetime,
        sesion_id: Any = None,
        orden_id: Any = None,
        infraccion_id: Any = None,
    ):
        """Inserta el movimiento y actualiza el saldo (misma transacción).

        `billetera` debe venir de `por_usuario(..., bloquear=True)`.
        """
        signo = 1 if tipo == "CREDITO" else -1
        saldo = billetera["saldo_centavos"] + signo * monto_centavos
        movimiento = await self._uno(
            f"""
            INSERT INTO movimientos_billetera
                (billetera_id, tipo, concepto, monto_centavos,
                 saldo_resultante_centavos, referencia, sesion_id, orden_id,
                 infraccion_id, creado_en)
            VALUES (:b, CAST(:tipo AS movimiento_tipo),
                    CAST(:concepto AS movimiento_concepto), :monto, :saldo,
                    :referencia, :sesion_id, :orden_id, :infraccion_id, :ahora)
            RETURNING {COLUMNAS_MOV}
            """,
            b=billetera["id"],
            tipo=tipo,
            concepto=concepto,
            monto=monto_centavos,
            saldo=saldo,
            referencia=referencia,
            sesion_id=sesion_id,
            orden_id=orden_id,
            infraccion_id=infraccion_id,
            ahora=ahora,
        )
        await self._ejecutar(
            """UPDATE billeteras SET saldo_centavos = :saldo, actualizado_en = :ahora
               WHERE id = :b""",
            saldo=saldo,
            ahora=ahora,
            b=billetera["id"],
        )
        billetera["saldo_centavos"] = saldo
        return movimiento

    async def movimientos(
        self, billetera_id: Any, limite: int, cursor: tuple[datetime, str] | None
    ):
        filtro = ""
        params: dict[str, Any] = {"b": billetera_id, "limite": limite}
        if cursor:
            filtro = " AND (creado_en, id) < (:c_en, CAST(:c_id AS UUID))"
            params.update(c_en=cursor[0], c_id=cursor[1])
        return await self._todos(
            f"""SELECT {COLUMNAS_MOV} FROM movimientos_billetera
                WHERE billetera_id = :b{filtro}
                ORDER BY creado_en DESC, id DESC LIMIT :limite""",
            **params,
        )

    # --- Órdenes de recarga -------------------------------------------------
    async def expirar_ordenes_vencidas(self, usuario_id: Any, ahora: datetime) -> None:
        await self._ejecutar(
            """UPDATE ordenes_recarga SET estado = 'EXPIRADA'
               WHERE usuario_id = :u AND estado = 'PENDIENTE'
                 AND expira_en <= :ahora""",
            u=usuario_id,
            ahora=ahora,
        )

    async def orden_pendiente(self, usuario_id: Any):
        return await self._uno(
            f"""SELECT {COLUMNAS_ORDEN} FROM ordenes_recarga
                WHERE usuario_id = :u AND estado = 'PENDIENTE'""",
            u=usuario_id,
        )

    async def crear_orden(
        self,
        usuario_id: Any,
        codigo: str,
        monto_centavos: int,
        ahora: datetime,
        expira_en: datetime,
    ):
        """Devuelve la orden o `None` si el código ya existía."""
        return await self._uno(
            f"""
            INSERT INTO ordenes_recarga
                (usuario_id, codigo, monto_centavos, expira_en, creada_en)
            VALUES (:u, :codigo, :monto, :expira, :ahora)
            ON CONFLICT (codigo) DO NOTHING
            RETURNING {COLUMNAS_ORDEN}
            """,
            u=usuario_id,
            codigo=codigo,
            monto=monto_centavos,
            expira=expira_en,
            ahora=ahora,
        )

    async def orden_por_id(self, orden_id: Any):
        return await self._uno(
            f"SELECT {COLUMNAS_ORDEN} FROM ordenes_recarga WHERE id = :id", id=orden_id
        )

    async def orden_por_codigo(self, codigo: str):
        return await self._uno(
            f"SELECT {COLUMNAS_ORDEN} FROM ordenes_recarga "
            "WHERE codigo = :c FOR UPDATE",
            c=codigo,
        )

    async def marcar_orden_pagada(self, orden_id: Any, ahora: datetime) -> None:
        await self._ejecutar(
            """UPDATE ordenes_recarga SET estado = 'PAGADA', pagada_en = :ahora
               WHERE id = :id""",
            id=orden_id,
            ahora=ahora,
        )

    # --- Comprobantes bancarios ---------------------------------------------
    async def comprobante_existente(self, numero: str, mensaje_id: str):
        return await self._uno(
            """SELECT c.id, c.orden_id, o.usuario_id
               FROM comprobantes_bancarios c
               LEFT JOIN ordenes_recarga o ON o.id = c.orden_id
               WHERE c.numero_comprobante = :n OR c.mensaje_id = :m
               LIMIT 1""",
            n=numero,
            m=mensaje_id,
        )

    async def insertar_comprobante(self, datos: dict, ahora: datetime):
        """Devuelve el id o `None` si el número o el mensaje ya existían."""
        fila = await self._uno(
            """
            INSERT INTO comprobantes_bancarios
                (numero_comprobante, mensaje_id, banco, remitente, monto_centavos,
                 referencia, recibido_en, procesado_en, estado)
            VALUES (:numero_comprobante, :mensaje_id, CAST(:banco AS banco_enum),
                    :remitente, :monto_centavos, :referencia, :recibido_en, :ahora,
                    'PENDIENTE')
            ON CONFLICT DO NOTHING
            RETURNING id
            """,
            ahora=ahora,
            **datos,
        )
        return fila["id"] if fila else None

    async def cerrar_comprobante(
        self, comprobante_id: Any, estado: str, orden_id: Any, motivo: str | None
    ) -> None:
        await self._ejecutar(
            """UPDATE comprobantes_bancarios
               SET estado = CAST(:estado AS comprobante_estado), orden_id = :orden,
                   motivo_rechazo = :motivo
               WHERE id = :id""",
            id=comprobante_id,
            estado=estado,
            orden=orden_id,
            motivo=motivo,
        )
