"""Espejo de los esquemas del tag `Parqueo` en docs/openapi.yaml."""

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field

from app.schemas.comunes import EstadoFiscal, Exoneracion, ZonaCodigo


class SesionCrear(BaseModel):
    vehiculo_id: UUID
    latitud: float = Field(ge=-5.5, le=-3.5)
    longitud: float = Field(ge=-80.5, le=-78.5)
    precision_m: float | None = Field(default=None, ge=0)


class SesionFinalizar(BaseModel):
    latitud: float | None = None
    longitud: float | None = None


class SesionParqueo(BaseModel):
    id: UUID
    vehiculo_id: UUID
    placa: str
    tramo_id: UUID
    tramo_nombre: str
    zona_codigo: ZonaCodigo
    estado: Literal["ACTIVA", "FINALIZADA", "EXPIRADA"]
    estado_fiscal: EstadoFiscal
    inicio_en: datetime
    vence_en: datetime
    fin_en: datetime | None = None
    minutos_transcurridos: int
    minutos_restantes: int
    tarifa_hora_centavos: int
    tarifa_bloque_centavos: int
    bloque_minutos: int
    maximo_minutos: int
    monto_reservado_centavos: int
    monto_cobrado_centavos: int | None = None
    reembolso_centavos: int | None = None
    exoneracion: Exoneracion = "NINGUNA"


class SesionVigente(BaseModel):
    sesion: SesionParqueo | None = None
