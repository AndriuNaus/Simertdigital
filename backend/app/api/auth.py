"""Router del tag `Auth` de docs/openapi.yaml."""

from fastapi import APIRouter, Response

from app.api.deps import IpCliente, Sesion, Usuario
from app.schemas.auth import (
    LoginSolicitud,
    RecuperacionConfirmar,
    RecuperacionSolicitud,
    RefreshSolicitud,
    RegistroSolicitud,
    SesionAuth,
)
from app.schemas.auth import (
    Usuario as UsuarioEsquema,
)
from app.services import auth as servicio

router = APIRouter(prefix="/auth", tags=["Auth"])


@router.post("/login", response_model=SesionAuth)
async def login(datos: LoginSolicitud, sesion: Sesion, ip: IpCliente) -> SesionAuth:
    return await servicio.iniciar_sesion(sesion, datos, ip)


@router.post("/registro", response_model=SesionAuth, status_code=201)
async def registro(
    datos: RegistroSolicitud, sesion: Sesion, ip: IpCliente
) -> SesionAuth:
    return await servicio.registrar(sesion, datos, ip)


@router.post("/recuperacion", status_code=202)
async def recuperacion(
    datos: RecuperacionSolicitud, sesion: Sesion, ip: IpCliente
) -> Response:
    await servicio.solicitar_recuperacion(sesion, datos, ip)
    return Response(status_code=202)


@router.post("/recuperacion/confirmar", status_code=204)
async def confirmar(
    datos: RecuperacionConfirmar, sesion: Sesion, ip: IpCliente
) -> Response:
    await servicio.confirmar_recuperacion(sesion, datos, ip)
    return Response(status_code=204)


@router.post("/refresh", response_model=SesionAuth)
async def refresh(datos: RefreshSolicitud, sesion: Sesion) -> SesionAuth:
    return await servicio.renovar(sesion, datos.refresh_token)


@router.get("/me", response_model=UsuarioEsquema)
async def me(usuario: Usuario) -> UsuarioEsquema:
    return servicio.a_usuario(usuario)
