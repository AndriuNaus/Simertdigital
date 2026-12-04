"""Router del tag `Vehículos` de docs/openapi.yaml."""

from uuid import UUID

from fastapi import APIRouter

from app.api.deps import Admin, Conductor, Sesion, Usuario
from app.schemas.vehiculos import (
    ListaVehiculos,
    NfcRevocar,
    NfcVincular,
    NfcVinculo,
    Vehiculo,
    VehiculoCrear,
)
from app.services import vehiculos as servicio

router = APIRouter(prefix="/vehiculos", tags=["Vehículos"])


@router.get("", response_model=ListaVehiculos)
async def listar(sesion: Sesion, usuario: Conductor) -> ListaVehiculos:
    return await servicio.listar(sesion, usuario)


@router.post("", response_model=Vehiculo, status_code=201)
async def crear(datos: VehiculoCrear, sesion: Sesion, usuario: Conductor) -> Vehiculo:
    return await servicio.crear(sesion, usuario, datos)


@router.get("/{vehiculo_id}", response_model=Vehiculo)
async def detalle(vehiculo_id: UUID, sesion: Sesion, usuario: Usuario) -> Vehiculo:
    return await servicio.obtener(sesion, usuario, vehiculo_id)


@router.post("/{vehiculo_id}/nfc", response_model=NfcVinculo, status_code=201)
async def vincular_nfc(
    vehiculo_id: UUID, datos: NfcVincular, sesion: Sesion, usuario: Conductor
) -> NfcVinculo:
    return await servicio.vincular_nfc(sesion, usuario, vehiculo_id, datos)


@router.delete("/{vehiculo_id}/nfc", response_model=NfcVinculo)
async def revocar_nfc(
    vehiculo_id: UUID, datos: NfcRevocar, sesion: Sesion, admin: Admin
) -> NfcVinculo:
    return await servicio.revocar_nfc(sesion, admin, vehiculo_id, datos.motivo)
