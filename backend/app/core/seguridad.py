"""Contraseñas Argon2id y JWT con roles (CONVENCIONES.md §9, ADR-0010)."""

import hashlib
import hmac
import uuid
from datetime import datetime, timedelta
from typing import Literal

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError

from app.core import reloj
from app.core.config import obtener_configuracion

TipoToken = Literal["access", "refresh"]

_hasher = PasswordHasher()


def hashear_contrasena(contrasena: str) -> str:
    return _hasher.hash(contrasena)


def verificar_contrasena(contrasena_hash: str, contrasena: str) -> bool:
    try:
        return _hasher.verify(contrasena_hash, contrasena)
    except (VerificationError, InvalidHashError):
        return False


def sha256_hex(texto: str) -> str:
    return hashlib.sha256(texto.encode()).hexdigest()


def emitir_token(usuario_id: str, rol: str, tipo: TipoToken) -> tuple[str, datetime]:
    """Devuelve el token y su vencimiento."""
    cfg = obtener_configuracion()
    emitido = reloj.ahora()
    duracion = (
        timedelta(minutes=cfg.access_minutos)
        if tipo == "access"
        else timedelta(days=cfg.refresh_dias)
    )
    expira = emitido + duracion
    claims = {
        "sub": usuario_id,
        "rol": rol,
        "tipo": tipo,
        "iat": int(emitido.timestamp()),
        "exp": int(expira.timestamp()),
        "jti": str(uuid.uuid4()),
    }
    token = jwt.encode(claims, cfg.jwt_secreto, algorithm=cfg.jwt_algoritmo)
    return token, expira.replace(microsecond=0)


def decodificar_token(token: str, tipo: TipoToken) -> dict | None:
    """Claims del token si es válido, vigente y del tipo pedido; si no, `None`."""
    cfg = obtener_configuracion()
    try:
        claims = jwt.decode(
            token,
            cfg.jwt_secreto,
            algorithms=[cfg.jwt_algoritmo],
            options={
                "require": ["sub", "rol", "exp", "iat", "jti"],
                # exp se valida abajo con el reloj del servidor; iat no se
                # valida para no depender del reloj del sistema operativo.
                "verify_exp": False,
                "verify_iat": False,
            },
        )
    except jwt.PyJWTError:
        return None
    # El vencimiento se compara con el reloj del servidor (sustituible en pruebas).
    if claims.get("tipo") != tipo or claims["exp"] <= reloj.ahora().timestamp():
        return None
    return claims


def firmar(mensaje: str) -> str:
    secreto = obtener_configuracion().jwt_secreto.encode()
    return hmac.new(secreto, mensaje.encode(), hashlib.sha256).hexdigest()


def firma_valida(mensaje: str, firma: str) -> bool:
    return hmac.compare_digest(firmar(mensaje), firma)
