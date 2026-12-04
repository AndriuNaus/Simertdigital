"""Dependencias comunes de los routers: sesión de BD, usuario y roles."""

from collections.abc import Callable
from typing import Annotated, Any
from uuid import UUID

from fastapi import Depends, Header, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.base_datos import obtener_sesion
from app.core.errores import sin_permiso
from app.services.auth import no_autenticado, usuario_del_token

Sesion = Annotated[AsyncSession, Depends(obtener_sesion)]
ClaveIdempotencia = Annotated[
    UUID,
    Header(alias="Idempotency-Key", description="UUID v4 generado por el cliente."),
]


def ip_cliente(request: Request) -> str:
    return request.client.host if request.client else "desconocida"


async def _usuario_token(request: Request, sesion: AsyncSession):
    cabecera = request.headers.get("Authorization", "")
    esquema, _, token = cabecera.partition(" ")
    if esquema.lower() != "bearer" or not token:
        raise no_autenticado("Debes iniciar sesión.")
    return await usuario_del_token(sesion, token.strip())


async def usuario_actual(request: Request, sesion: Sesion):
    usuario = await _usuario_token(request, sesion)
    # CONVENCIONES.md §9: el token de SERVICIO solo llama a /billetera/acreditaciones.
    if usuario["rol"] == "SERVICIO":
        raise sin_permiso(
            "El token de servicio solo puede acreditar recargas.",
            {"rol_actual": "SERVICIO"},
        )
    return usuario


async def servicio_actual(request: Request, sesion: Sesion):
    usuario = await _usuario_token(request, sesion)
    if usuario["rol"] != "SERVICIO":
        raise sin_permiso(
            "Esta operación requiere rol SERVICIO.", {"rol_actual": usuario["rol"]}
        )
    return usuario


def requiere_rol(*roles: str) -> Callable[..., Any]:
    async def dependencia(usuario: Annotated[Any, Depends(usuario_actual)]):
        if usuario["rol"] not in roles:
            raise sin_permiso(
                f"Esta operación requiere rol {' o '.join(roles)}.",
                {"rol_actual": usuario["rol"]},
            )
        return usuario

    return dependencia


Usuario = Annotated[Any, Depends(usuario_actual)]
Conductor = Annotated[Any, Depends(requiere_rol("CONDUCTOR"))]
Controlador = Annotated[Any, Depends(requiere_rol("CONTROLADOR"))]
Admin = Annotated[Any, Depends(requiere_rol("ADMIN"))]
Servicio = Annotated[Any, Depends(servicio_actual)]
IpCliente = Annotated[str, Depends(ip_cliente)]
