"""Casos de uso del tag `Vehículos` (RF-01, ADR-0007)."""

from typing import Any

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core import reloj
from app.core.base_datos import en_transaccion
from app.core.errores import ErrorDominio, no_encontrado, sin_permiso, validacion
from app.repositories.auditoria import RepositorioAuditoria
from app.repositories.vehiculos import RepositorioVehiculos
from app.schemas.vehiculos import (
    ExoneracionAsignar,
    ExoneracionRevocar,
    ListaVehiculos,
    NfcVincular,
    NfcVinculo,
    Vehiculo,
    VehiculoCrear,
)
from app.services.comun import a_nfc, a_vehiculo, restriccion


def _no_existe(vehiculo_id: Any) -> ErrorDominio:
    return no_encontrado(
        "No se encontró el vehículo.", {"vehiculo_id": str(vehiculo_id)}
    )


async def listar(sesion: AsyncSession, usuario) -> ListaVehiculos:
    filas = await RepositorioVehiculos(sesion).listar_por_usuario(usuario["id"])
    return ListaVehiculos(items=[a_vehiculo(f) for f in filas])


async def obtener(sesion: AsyncSession, usuario, vehiculo_id: Any) -> Vehiculo:
    fila = await RepositorioVehiculos(sesion).obtener(vehiculo_id)
    if not fila:
        raise _no_existe(vehiculo_id)
    if fila["usuario_id"] != usuario["id"] and usuario["rol"] not in (
        "ADMIN",
        "CONTROLADOR",
    ):
        raise sin_permiso("El vehículo pertenece a otro conductor.")
    return a_vehiculo(fila)


async def crear(sesion: AsyncSession, usuario, datos: VehiculoCrear) -> Vehiculo:
    repo = RepositorioVehiculos(sesion)

    async def transaccion():
        vehiculo_id = await repo.crear(usuario["id"], datos.model_dump(), reloj.ahora())
        if vehiculo_id is None:
            raise ErrorDominio(
                409,
                "PLACA_YA_REGISTRADA",
                f"La placa {datos.placa} ya está registrada.",
                {"placa": datos.placa},
            )
        return await repo.obtener(vehiculo_id)

    return a_vehiculo(await en_transaccion(sesion, transaccion))


async def vincular_nfc(
    sesion: AsyncSession, usuario, vehiculo_id: Any, datos: NfcVincular
) -> NfcVinculo:
    repo = RepositorioVehiculos(sesion)

    def nfc_usado() -> ErrorDominio:
        return ErrorDominio(
            409,
            "NFC_YA_VINCULADO",
            f"El sticker {datos.uid} ya está vinculado o fue revocado.",
            {"uid": datos.uid, "codigo_impreso": datos.codigo_impreso},
        )

    async def transaccion():
        vehiculo = await repo.bloquear(vehiculo_id)
        if not vehiculo:
            raise _no_existe(vehiculo_id)
        if vehiculo["usuario_id"] != usuario["id"]:
            raise sin_permiso("El vehículo pertenece a otro conductor.")
        if await repo.nfc_activo_del_vehiculo(vehiculo_id):
            raise ErrorDominio(
                409,
                "NFC_YA_VINCULADO",
                f"El vehículo {vehiculo['placa']} ya tiene un sticker activo.",
                {"vehiculo_id": str(vehiculo_id)},
            )
        if await repo.uid_o_codigo_usado(datos.uid, datos.codigo_impreso):
            raise nfc_usado()
        tag = await repo.vincular_nfc(
            vehiculo_id, datos.uid, datos.codigo_impreso, reloj.ahora()
        )
        await RepositorioAuditoria(sesion).registrar(
            actor_id=usuario["id"],
            accion="NFC_VINCULADO",
            entidad="nfc_tags",
            entidad_id=tag["id"],
            datos={"vehiculo_id": vehiculo_id, "uid": datos.uid},
        )
        return tag

    try:
        return a_nfc(await en_transaccion(sesion, transaccion))
    except IntegrityError as error:
        if (restriccion(error) or "").startswith("ux_nfc_"):
            raise nfc_usado() from error
        raise


async def revocar_nfc(sesion: AsyncSession, admin, vehiculo_id: Any, motivo: str):
    repo = RepositorioVehiculos(sesion)

    async def transaccion():
        if not await repo.bloquear(vehiculo_id):
            raise _no_existe(vehiculo_id)
        tag = await repo.nfc_activo_del_vehiculo(vehiculo_id)
        if not tag:
            raise no_encontrado(
                "El vehículo no tiene un sticker activo.",
                {"vehiculo_id": str(vehiculo_id)},
            )
        revocado = await repo.revocar_nfc(tag["id"], admin["id"], motivo, reloj.ahora())
        await RepositorioAuditoria(sesion).registrar(
            actor_id=admin["id"],
            accion="NFC_REVOCADO",
            entidad="nfc_tags",
            entidad_id=tag["id"],
            datos={"vehiculo_id": vehiculo_id, "uid": tag["uid"], "motivo": motivo},
        )
        return revocado

    return a_nfc(await en_transaccion(sesion, transaccion))


# --- Exoneraciones (Reglamento SIMERT, Art. 8-9 y Disp. Gral. Quinta) ----------
async def asignar_exoneracion(
    sesion: AsyncSession, admin, vehiculo_id: Any, datos: ExoneracionAsignar
) -> Vehiculo:
    if datos.tipo == "DISCAPACIDAD" and not (
        datos.salvoconducto_codigo and datos.beneficiario
    ):
        raise validacion(
            "La exoneración por discapacidad exige el código del salvoconducto"
            " y el nombre del beneficiario.",
            {"campos": ["salvoconducto_codigo", "beneficiario"]},
        )
    repo = RepositorioVehiculos(sesion)

    async def transaccion():
        if not await repo.bloquear(vehiculo_id):
            raise _no_existe(vehiculo_id)
        await repo.asignar_exoneracion(vehiculo_id, datos.model_dump())
        await RepositorioAuditoria(sesion).registrar(
            actor_id=admin["id"],
            accion="EXONERACION_ASIGNADA",
            entidad="vehiculos",
            entidad_id=vehiculo_id,
            datos=datos.model_dump(mode="json"),
        )
        return await repo.obtener(vehiculo_id)

    return a_vehiculo(await en_transaccion(sesion, transaccion))


async def revocar_exoneracion(
    sesion: AsyncSession, admin, vehiculo_id: Any, datos: ExoneracionRevocar
) -> Vehiculo:
    """Art. 9: el administrador revoca el salvoconducto por mal uso."""
    repo = RepositorioVehiculos(sesion)

    async def transaccion():
        vehiculo = await repo.bloquear(vehiculo_id)
        if not vehiculo:
            raise _no_existe(vehiculo_id)
        if vehiculo["exoneracion"] == "NINGUNA":
            raise ErrorDominio(
                409, "CONFLICTO", "El vehículo no tiene exoneración.", {}
            )
        await repo.quitar_exoneracion(vehiculo_id)
        await RepositorioAuditoria(sesion).registrar(
            actor_id=admin["id"],
            accion="EXONERACION_REVOCADA",
            entidad="vehiculos",
            entidad_id=vehiculo_id,
            datos={"tipo": vehiculo["exoneracion"], "motivo": datos.motivo},
        )
        return await repo.obtener(vehiculo_id)

    return a_vehiculo(await en_transaccion(sesion, transaccion))
