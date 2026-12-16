"""Routers de los tags `Infracciones` y `Administración` (TS-19, Reglamento
SIMERT, Resolución 33-A-2025)."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Query
from fastapi.responses import JSONResponse

from app.api.deps import Admin, ClaveIdempotencia, Conductor, Sesion, Usuario
from app.schemas.comunes import PATRON_PLACA
from app.schemas.fiscalizacion import (
    Infraccion,
    InfraccionCambioEstado,
    PaginaInfracciones,
)
from app.schemas.vehiculos import ExoneracionAsignar, ExoneracionRevocar, Vehiculo
from app.services import infracciones as servicio
from app.services import vehiculos as servicio_vehiculos

router = APIRouter(prefix="/infracciones", tags=["Infracciones"])
router_admin = APIRouter(prefix="/admin", tags=["Administración"])

Limite = Annotated[int, Query(ge=1, le=100)]


@router.get("", response_model=PaginaInfracciones)
async def por_placa(
    sesion: Sesion,
    usuario: Usuario,
    placa: Annotated[str, Query(pattern=PATRON_PLACA)],
    limite: Limite = 20,
    cursor: str | None = None,
) -> PaginaInfracciones:
    return await servicio.por_placa(sesion, usuario, placa, limite, cursor)


@router.post("/{infraccion_id}/pago", response_model=Infraccion)
async def pagar(
    infraccion_id: UUID, clave: ClaveIdempotencia, sesion: Sesion, usuario: Conductor
) -> JSONResponse:
    codigo, cuerpo = await servicio.pagar(sesion, usuario, infraccion_id, clave)
    return JSONResponse(status_code=codigo, content=cuerpo)


@router_admin.post("/infracciones/{infraccion_id}/estado", response_model=Infraccion)
async def cambiar_estado(
    infraccion_id: UUID, datos: InfraccionCambioEstado, sesion: Sesion, admin: Admin
) -> Infraccion:
    return await servicio.cambiar_estado(sesion, admin, infraccion_id, datos)


@router_admin.put("/vehiculos/{vehiculo_id}/exoneracion", response_model=Vehiculo)
async def asignar_exoneracion(
    vehiculo_id: UUID, datos: ExoneracionAsignar, sesion: Sesion, admin: Admin
) -> Vehiculo:
    return await servicio_vehiculos.asignar_exoneracion(
        sesion, admin, vehiculo_id, datos
    )


@router_admin.post(
    "/vehiculos/{vehiculo_id}/exoneracion/revocar", response_model=Vehiculo
)
async def revocar_exoneracion(
    vehiculo_id: UUID, datos: ExoneracionRevocar, sesion: Sesion, admin: Admin
) -> Vehiculo:
    return await servicio_vehiculos.revocar_exoneracion(
        sesion, admin, vehiculo_id, datos
    )
