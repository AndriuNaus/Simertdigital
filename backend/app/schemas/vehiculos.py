"""Espejo de los esquemas del tag `Vehículos` en docs/openapi.yaml."""

from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

from app.schemas.comunes import PATRON_PLACA, CodigoImpreso


class VehiculoCrear(BaseModel):
    placa: str = Field(pattern=PATRON_PLACA)
    marca: str = Field(min_length=1, max_length=60)
    modelo: str = Field(min_length=1, max_length=60)
    anio: int | None = Field(default=None, ge=1950, le=2100)
    color: str | None = Field(default=None, max_length=30)

    @field_validator("placa", mode="before")
    @classmethod
    def normalizar_placa(cls, valor: object) -> object:
        return valor.strip().upper() if isinstance(valor, str) else valor


class NfcVincular(BaseModel):
    uid: str = Field(min_length=1, max_length=32)
    codigo_impreso: CodigoImpreso

    @field_validator("uid", mode="before")
    @classmethod
    def normalizar_uid(cls, valor: object) -> object:
        return valor.strip().upper() if isinstance(valor, str) else valor


class NfcRevocar(BaseModel):
    motivo: str = Field(min_length=10, max_length=300)


class NfcVinculo(BaseModel):
    vehiculo_id: UUID
    uid: str
    codigo_impreso: str
    estado: Literal["ACTIVO", "REVOCADO"]
    vinculado_en: datetime
    revocado_en: datetime | None = None
    motivo_revocacion: str | None = None


class ExoneracionVehiculo(BaseModel):
    """Art. 8-9 y Disp. Gral. Quinta del Reglamento SIMERT (TS-19)."""

    tipo: Literal["DISCAPACIDAD", "ELECTRICO"]
    salvoconducto_codigo: str | None = None
    beneficiario: str | None = None
    vigente_hasta: date | None = None
    vigente: bool


class ExoneracionAsignar(BaseModel):
    tipo: Literal["DISCAPACIDAD", "ELECTRICO"]
    salvoconducto_codigo: str | None = Field(default=None, min_length=3, max_length=30)
    beneficiario: str | None = Field(default=None, min_length=3, max_length=160)
    vigente_hasta: date | None = None


class ExoneracionRevocar(BaseModel):
    motivo: str = Field(min_length=10, max_length=300)


class Vehiculo(BaseModel):
    id: UUID
    placa: str
    marca: str
    modelo: str
    anio: int | None = None
    color: str | None = None
    nfc: NfcVinculo | None = None
    exoneracion: ExoneracionVehiculo | None = None
    creado_en: datetime


class ListaVehiculos(BaseModel):
    items: list[Vehiculo]
