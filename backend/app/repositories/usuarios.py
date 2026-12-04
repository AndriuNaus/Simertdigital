"""Tablas `usuarios`, `billeteras` (alta) y `recuperaciones_contrasena`."""

from datetime import datetime
from typing import Any

from app.repositories.base import RepositorioBase

COLUMNAS = """id, identificacion, nombres, apellidos, email::text AS email,
              contrasena_hash, rol::text AS rol, activo, creado_en, actualizado_en"""


class RepositorioUsuarios(RepositorioBase):
    async def por_id(self, usuario_id: Any):
        return await self._uno(
            f"SELECT {COLUMNAS} FROM usuarios WHERE id = :id", id=usuario_id
        )

    async def por_identificacion(self, identificacion: str):
        return await self._uno(
            f"SELECT {COLUMNAS} FROM usuarios WHERE identificacion = :i",
            i=identificacion,
        )

    async def por_email(self, email: str):
        return await self._uno(
            f"SELECT {COLUMNAS} FROM usuarios WHERE email = :e", e=email
        )

    async def crear(
        self,
        *,
        identificacion: str,
        nombres: str,
        apellidos: str,
        email: str | None,
        contrasena_hash: str,
        rol: str,
        ahora: datetime,
    ):
        return await self._uno(
            f"""
            INSERT INTO usuarios (identificacion, nombres, apellidos, email,
                                  contrasena_hash, rol, creado_en, actualizado_en)
            VALUES (:identificacion, :nombres, :apellidos, :email,
                    :contrasena_hash, CAST(:rol AS rol_usuario), :ahora, :ahora)
            RETURNING {COLUMNAS}
            """,
            identificacion=identificacion,
            nombres=nombres,
            apellidos=apellidos,
            email=email,
            contrasena_hash=contrasena_hash,
            rol=rol,
            ahora=ahora,
        )

    async def crear_billetera(self, usuario_id: Any, ahora: datetime) -> None:
        await self._ejecutar(
            """
            INSERT INTO billeteras (usuario_id, actualizado_en)
            VALUES (:u, :ahora)
            """,
            u=usuario_id,
            ahora=ahora,
        )

    async def cambiar_contrasena(
        self, usuario_id: Any, contrasena_hash: str, ahora: datetime
    ) -> None:
        # `actualizado_en` marca el corte: los refresh_token emitidos antes
        # dejan de servir (ver services/auth.py).
        await self._ejecutar(
            """
            UPDATE usuarios SET contrasena_hash = :h, actualizado_en = :ahora
            WHERE id = :id
            """,
            h=contrasena_hash,
            ahora=ahora,
            id=usuario_id,
        )

    async def crear_recuperacion(
        self, usuario_id: Any, token_hash: str, ahora: datetime, expira_en: datetime
    ) -> None:
        await self._ejecutar(
            """
            INSERT INTO recuperaciones_contrasena
                (usuario_id, token_hash, expira_en, creada_en)
            VALUES (:u, :h, :expira, :ahora)
            """,
            u=usuario_id,
            h=token_hash,
            expira=expira_en,
            ahora=ahora,
        )

    async def recuperacion_vigente(self, token_hash: str, ahora: datetime):
        return await self._uno(
            """
            SELECT id, usuario_id FROM recuperaciones_contrasena
            WHERE token_hash = :h AND usado_en IS NULL AND expira_en > :ahora
            FOR UPDATE
            """,
            h=token_hash,
            ahora=ahora,
        )

    async def marcar_recuperacion_usada(self, usuario_id: Any, ahora: datetime) -> None:
        # Se invalidan también los otros enlaces pendientes del mismo usuario.
        await self._ejecutar(
            """
            UPDATE recuperaciones_contrasena SET usado_en = :ahora
            WHERE usuario_id = :u AND usado_en IS NULL
            """,
            u=usuario_id,
            ahora=ahora,
        )
