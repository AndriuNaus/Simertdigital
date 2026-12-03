"""Router del tag `Sistema` de docs/openapi.yaml."""

from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.base_datos import obtener_sesion
from app.core.config import obtener_configuracion
from app.repositories.sistema import RepositorioSistema
from app.schemas.sistema import Salud
from app.services.sistema import consultar_salud

router = APIRouter(tags=["Sistema"])


def obtener_repositorio_sistema(
    sesion: Annotated[AsyncSession, Depends(obtener_sesion)],
) -> RepositorioSistema:
    return RepositorioSistema(sesion)


@router.get("/health", response_model=Salud, response_model_exclude_none=True)
async def salud(
    repositorio: Annotated[RepositorioSistema, Depends(obtener_repositorio_sistema)],
) -> Salud:
    return await consultar_salud(repositorio, obtener_configuracion().version_servicio)
