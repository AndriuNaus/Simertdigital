"""Router del tag `Parqueo` de docs/openapi.yaml."""

from uuid import UUID

from fastapi import APIRouter
from fastapi.responses import JSONResponse

from app.api.deps import ClaveIdempotencia, Conductor, Sesion
from app.schemas.parqueo import (
    SesionCrear,
    SesionFinalizar,
    SesionParqueo,
    SesionVigente,
)
from app.services import parqueo as servicio

router = APIRouter(prefix="/parqueos", tags=["Parqueo"])


@router.post("", response_model=SesionParqueo, status_code=201)
async def iniciar(
    datos: SesionCrear, clave: ClaveIdempotencia, sesion: Sesion, usuario: Conductor
) -> JSONResponse:
    codigo, cuerpo = await servicio.iniciar(sesion, usuario, clave, datos)
    return JSONResponse(status_code=codigo, content=cuerpo)


@router.get("/activo", response_model=SesionVigente)
async def activo(
    sesion: Sesion, usuario: Conductor, vehiculo_id: UUID | None = None
) -> SesionVigente:
    return await servicio.vigente(sesion, usuario, vehiculo_id)


@router.get("/{sesion_id}", response_model=SesionParqueo)
async def detalle(sesion_id: UUID, sesion: Sesion, usuario: Conductor) -> SesionParqueo:
    return await servicio.detalle(sesion, usuario, sesion_id)


@router.post("/{sesion_id}/finalizar", response_model=SesionParqueo)
async def finalizar(
    sesion_id: UUID,
    clave: ClaveIdempotencia,
    sesion: Sesion,
    usuario: Conductor,
    datos: SesionFinalizar | None = None,
) -> JSONResponse:
    cuerpo = datos.model_dump(mode="json", exclude_none=True) if datos else {}
    codigo, respuesta = await servicio.finalizar(
        sesion, usuario, sesion_id, clave, cuerpo
    )
    return JSONResponse(status_code=codigo, content=respuesta)
