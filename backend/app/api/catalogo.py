"""Router del tag `Catálogo` de docs/openapi.yaml (público)."""

from fastapi import APIRouter

from app.api.deps import Sesion
from app.schemas.catalogo import ListaTramos, ListaZonas
from app.services import catalogo as servicio

router = APIRouter(tags=["Catálogo"])


@router.get("/zonas", response_model=ListaZonas)
async def zonas(sesion: Sesion) -> ListaZonas:
    return await servicio.zonas(sesion)


@router.get("/zonas/{zona_codigo}/tramos", response_model=ListaTramos)
async def tramos(zona_codigo: str, sesion: Sesion) -> ListaTramos:
    return await servicio.tramos(sesion, zona_codigo)
