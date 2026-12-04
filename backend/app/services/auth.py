"""Casos de uso del tag `Auth` (RF-01, ADR-0010, ADR-0011)."""

import asyncio
import secrets
from datetime import timedelta

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core import reloj
from app.core.base_datos import en_transaccion
from app.core.errores import ErrorDominio
from app.core.limite import limitador
from app.core.seguridad import (
    decodificar_token,
    emitir_token,
    hashear_contrasena,
    sha256_hex,
    verificar_contrasena,
)
from app.repositories.auditoria import RepositorioAuditoria
from app.repositories.usuarios import RepositorioUsuarios
from app.schemas.auth import (
    LoginSolicitud,
    RecuperacionConfirmar,
    RecuperacionSolicitud,
    RegistroSolicitud,
    SesionAuth,
    Usuario,
)
from app.services import correo
from app.services.comun import restriccion

VIGENCIA_RECUPERACION = timedelta(minutes=30)


def no_autenticado(mensaje: str = "El token no es válido o expiró.") -> ErrorDominio:
    return ErrorDominio(401, "NO_AUTENTICADO", mensaje)


def a_usuario(fila) -> Usuario:
    return Usuario(**{k: fila[k] for k in Usuario.model_fields})


def sesion_auth(fila) -> SesionAuth:
    usuario_id, rol = str(fila["id"]), fila["rol"]
    access, expira = emitir_token(usuario_id, rol, "access")
    refresh, _ = emitir_token(usuario_id, rol, "refresh")
    return SesionAuth(
        access_token=access,
        refresh_token=refresh,
        expira_en=expira,
        usuario=a_usuario(fila),
    )


async def iniciar_sesion(sesion: AsyncSession, datos: LoginSolicitud, ip: str):
    limitador.verificar(f"login:{ip}:{datos.identificacion}", maximo=10, ventana_s=60)
    fila = await RepositorioUsuarios(sesion).por_identificacion(datos.identificacion)
    valida = fila is not None and await asyncio.to_thread(
        verificar_contrasena, fila["contrasena_hash"], datos.contrasena
    )
    if not valida or not fila["activo"]:
        raise no_autenticado("Identificación o contraseña incorrecta.")
    return sesion_auth(fila)


async def registrar(sesion: AsyncSession, datos: RegistroSolicitud, ip: str):
    limitador.verificar(f"registro:{ip}", maximo=5, ventana_s=60)
    contrasena_hash = await asyncio.to_thread(hashear_contrasena, datos.contrasena)
    usuarios = RepositorioUsuarios(sesion)

    def ya_registrado(campo: str) -> ErrorDominio:
        mensaje = (
            "Ya existe una cuenta con esa cédula."
            if campo == "identificacion"
            else "Ya existe una cuenta con ese correo."
        )
        return ErrorDominio(409, "USUARIO_YA_REGISTRADO", mensaje, {"campo": campo})

    async def transaccion():
        if await usuarios.por_identificacion(datos.identificacion):
            raise ya_registrado("identificacion")
        if datos.email and await usuarios.por_email(datos.email):
            raise ya_registrado("email")
        ahora = reloj.ahora()
        fila = await usuarios.crear(
            identificacion=datos.identificacion,
            nombres=datos.nombres.strip(),
            apellidos=datos.apellidos.strip(),
            email=datos.email,
            contrasena_hash=contrasena_hash,
            rol="CONDUCTOR",
            ahora=ahora,
        )
        await usuarios.crear_billetera(fila["id"], ahora)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=fila["id"],
            accion="USUARIO_REGISTRADO",
            entidad="usuarios",
            entidad_id=fila["id"],
            datos={"rol": "CONDUCTOR"},
        )
        return fila

    try:
        fila = await en_transaccion(sesion, transaccion)
    except IntegrityError as error:
        nombre = restriccion(error) or ""
        raise ya_registrado(
            "email" if "email" in nombre else "identificacion"
        ) from error
    return sesion_auth(fila)


async def solicitar_recuperacion(
    sesion: AsyncSession, datos: RecuperacionSolicitud, ip: str
) -> None:
    limitador.verificar(f"recuperacion:{ip}", maximo=5, ventana_s=600)
    usuarios = RepositorioUsuarios(sesion)
    token = secrets.token_urlsafe(32)

    async def transaccion():
        fila = (
            await usuarios.por_identificacion(datos.identificacion)
            if datos.identificacion
            else await usuarios.por_email(datos.email)
        )
        if not fila or not fila["activo"] or not fila["email"]:
            return None
        ahora = reloj.ahora()
        await usuarios.crear_recuperacion(
            fila["id"], sha256_hex(token), ahora, ahora + VIGENCIA_RECUPERACION
        )
        return fila["email"]

    destino = await en_transaccion(sesion, transaccion)
    if destino:
        await correo.enviar_recuperacion(destino, token)


async def confirmar_recuperacion(
    sesion: AsyncSession, datos: RecuperacionConfirmar, ip: str
) -> None:
    limitador.verificar(f"confirmar:{ip}", maximo=10, ventana_s=600)
    contrasena_hash = await asyncio.to_thread(
        hashear_contrasena, datos.contrasena_nueva
    )
    usuarios = RepositorioUsuarios(sesion)

    async def transaccion():
        ahora = reloj.ahora()
        recuperacion = await usuarios.recuperacion_vigente(
            sha256_hex(datos.token), ahora
        )
        if not recuperacion:
            raise ErrorDominio(
                422,
                "TOKEN_RECUPERACION_INVALIDO",
                "El enlace expiró o ya fue usado. Solicita uno nuevo.",
            )
        usuario_id = recuperacion["usuario_id"]
        await usuarios.cambiar_contrasena(usuario_id, contrasena_hash, ahora)
        await usuarios.marcar_recuperacion_usada(usuario_id, ahora)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=usuario_id,
            accion="CONTRASENA_RESTABLECIDA",
            entidad="usuarios",
            entidad_id=usuario_id,
        )

    await en_transaccion(sesion, transaccion)


async def renovar(sesion: AsyncSession, refresh_token: str) -> SesionAuth:
    claims = decodificar_token(refresh_token, "refresh")
    if not claims:
        raise no_autenticado()
    fila = await RepositorioUsuarios(sesion).por_id(claims["sub"])
    if not fila or not fila["activo"]:
        raise no_autenticado()
    # Al restablecer la contraseña se actualiza `actualizado_en`: los refresh
    # emitidos antes de ese segundo quedan revocados sin tabla adicional.
    if claims["iat"] < int(fila["actualizado_en"].timestamp()):
        raise no_autenticado()
    return sesion_auth(fila)


async def usuario_del_token(sesion: AsyncSession, token: str):
    claims = decodificar_token(token, "access")
    if not claims:
        raise no_autenticado()
    fila = await RepositorioUsuarios(sesion).por_id(claims["sub"])
    if not fila or not fila["activo"]:
        raise no_autenticado()
    return fila
