"""Router del tag `Billetera` de docs/openapi.yaml."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Query
from fastapi.responses import JSONResponse

from app.api.deps import ClaveIdempotencia, Conductor, Servicio, Sesion
from app.schemas.billetera import (
    AcreditacionCrear,
    AcreditacionResultado,
    Billetera,
    OrdenRecarga,
    OrdenRecargaCrear,
    PaginaMovimientos,
)
from app.services import billetera as servicio

router = APIRouter(prefix="/billetera", tags=["Billetera"])

Limite = Annotated[int, Query(ge=1, le=100)]


@router.get("", response_model=Billetera)
async def obtener(sesion: Sesion, usuario: Conductor) -> Billetera:
    return await servicio.obtener(sesion, usuario)


@router.get("/movimientos", response_model=PaginaMovimientos)
async def movimientos(
    sesion: Sesion, usuario: Conductor, limite: Limite = 20, cursor: str | None = None
) -> PaginaMovimientos:
    return await servicio.movimientos(sesion, usuario, limite, cursor)


@router.post("/recargas", response_model=OrdenRecarga, status_code=201)
async def crear_recarga(
    datos: OrdenRecargaCrear, sesion: Sesion, usuario: Conductor
) -> OrdenRecarga:
    return await servicio.crear_orden(sesion, usuario, datos.monto_centavos)


@router.get("/recargas/{orden_id}", response_model=OrdenRecarga)
async def obtener_recarga(
    orden_id: UUID, sesion: Sesion, usuario: Conductor
) -> OrdenRecarga:
    return await servicio.obtener_orden(sesion, usuario, orden_id)


@router.post("/acreditaciones", response_model=AcreditacionResultado)
async def acreditar(
    datos: AcreditacionCrear,
    clave: ClaveIdempotencia,
    sesion: Sesion,
    servicio_worker: Servicio,
) -> JSONResponse:
    codigo, cuerpo = await servicio.acreditar(sesion, servicio_worker, clave, datos)
    return JSONResponse(status_code=codigo, content=cuerpo)
