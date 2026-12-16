"""Routers del tag `Fiscalización` de docs/openapi.yaml."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, File, Form, Query, UploadFile
from fastapi.responses import FileResponse

from app.api.deps import Controlador, Sesion
from app.schemas.comunes import PATRON_CODIGO_IMPRESO, EvidenciaTipo
from app.schemas.fiscalizacion import (
    ConsultaFiscal,
    Infraccion,
    InfraccionCrear,
    PaginaInfracciones,
    PaginaVerificaciones,
    ResumenFiscalizacion,
)
from app.services import fiscalizacion as servicio

router = APIRouter(prefix="/fiscalizacion", tags=["Fiscalización"])
router_evidencias = APIRouter(tags=["Fiscalización"])

Limite = Annotated[int, Query(ge=1, le=100)]


@router.get("/consulta", response_model=ConsultaFiscal)
async def consulta(
    sesion: Sesion,
    controlador: Controlador,
    nfc_uid: str | None = None,
    codigo_impreso: Annotated[str | None, Query(pattern=PATRON_CODIGO_IMPRESO)] = None,
    placa: str | None = None,
) -> ConsultaFiscal:
    return await servicio.consultar(sesion, controlador, nfc_uid, codigo_impreso, placa)


@router.get("/resumen", response_model=ResumenFiscalizacion)
async def resumen(sesion: Sesion, controlador: Controlador) -> ResumenFiscalizacion:
    return await servicio.resumen(sesion, controlador)


@router.get("/verificaciones", response_model=PaginaVerificaciones)
async def verificaciones(
    sesion: Sesion,
    controlador: Controlador,
    limite: Limite = 20,
    cursor: str | None = None,
) -> PaginaVerificaciones:
    return await servicio.verificaciones(sesion, controlador, limite, cursor)


@router.get("/infracciones", response_model=PaginaInfracciones)
async def infracciones(
    sesion: Sesion,
    controlador: Controlador,
    limite: Limite = 20,
    cursor: str | None = None,
) -> PaginaInfracciones:
    return await servicio.infracciones(sesion, controlador, limite, cursor)


@router.post("/infracciones", response_model=Infraccion, status_code=201)
async def registrar_infraccion(
    datos: InfraccionCrear, sesion: Sesion, controlador: Controlador
) -> Infraccion:
    return await servicio.registrar_infraccion(sesion, controlador, datos)


@router.post("/infracciones/{infraccion_id}/evidencia", response_model=Infraccion)
async def adjuntar_evidencia(
    infraccion_id: UUID,
    sesion: Sesion,
    controlador: Controlador,
    foto: Annotated[UploadFile, File()],
    tipo: Annotated[EvidenciaTipo, Form()] = "INCUMPLIMIENTO",
) -> Infraccion:
    contenido = await foto.read(servicio.MAXIMO_EVIDENCIA_BYTES + 1)
    return await servicio.adjuntar_evidencia(
        sesion, controlador, infraccion_id, contenido, foto.content_type, tipo
    )


@router_evidencias.get("/evidencias/{infraccion_id}", response_class=FileResponse)
async def evidencia(
    infraccion_id: UUID,
    expira: int,
    firma: str,
    sesion: Sesion,
    tipo: EvidenciaTipo | None = None,
) -> FileResponse:
    ruta, mime = await servicio.archivo_evidencia(
        sesion, infraccion_id, expira, firma, tipo
    )
    return FileResponse(ruta, media_type=mime)
