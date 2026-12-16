"""Espejo de los esquemas del tag `Fiscalización` en docs/openapi.yaml."""

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator, model_validator

from app.schemas.comunes import (
    PATRON_PLACA,
    EstadoFiscal,
    EvidenciaTipo,
    InfraccionEstado,
    InfraccionMotivo,
    MetodoConsulta,
    ZonaCodigo,
)
from app.schemas.parqueo import SesionParqueo
from app.schemas.vehiculos import Vehiculo


class InfraccionSugerida(BaseModel):
    minutos_excedidos: int
    monto_centavos: int
    cepo: bool
    grua: bool


class ConsultaFiscal(BaseModel):
    consultado_por: MetodoConsulta
    vehiculo: Vehiculo
    sesion: SesionParqueo | None = None
    estado_fiscal: EstadoFiscal
    minutos_excedidos: int
    infraccion_sugerida: InfraccionSugerida | None = None
    consultado_en: datetime


class TurnoControlador(BaseModel):
    id: UUID
    zona_codigo: ZonaCodigo
    zona_nombre: str
    inicio_en: datetime
    fin_en: datetime


class ConteoPorEstado(BaseModel):
    ACTIVO: int = 0
    EN_GRACIA: int = 0
    VENCIDO: int = 0
    SIN_SESION: int = 0


class ResumenFiscalizacion(BaseModel):
    turno: TurnoControlador | None = None
    desde_en: datetime
    verificados: int
    por_estado: ConteoPorEstado


class Verificacion(BaseModel):
    id: UUID
    vehiculo_id: UUID
    placa: str
    metodo: MetodoConsulta
    estado_fiscal: EstadoFiscal
    tramo_nombre: str | None = None
    creada_en: datetime


class PaginaVerificaciones(BaseModel):
    items: list[Verificacion]
    siguiente_cursor: str | None = None


class InfraccionCrear(BaseModel):
    """Boleta de notificación (Art. 14). `EXCESO_TIEMPO` exige `sesion_id`;
    `SIN_REGISTRO` (Art. 6) exige `placa` y sirve también para placas que no
    están en la app (la sanción va al propietario, Art. 19)."""

    motivo: InfraccionMotivo = "EXCESO_TIEMPO"
    sesion_id: UUID | None = None
    placa: str | None = Field(default=None, pattern=PATRON_PLACA)
    observacion: str | None = Field(default=None, max_length=300)

    @field_validator("placa", mode="before")
    @classmethod
    def normalizar_placa(cls, valor: object) -> object:
        return valor.strip().upper() if isinstance(valor, str) else valor

    @model_validator(mode="after")
    def campos_del_motivo(self) -> "InfraccionCrear":
        if self.motivo == "EXCESO_TIEMPO" and self.sesion_id is None:
            raise ValueError("EXCESO_TIEMPO requiere sesion_id")
        if self.motivo == "SIN_REGISTRO" and self.placa is None:
            raise ValueError("SIN_REGISTRO requiere placa")
        return self


class EvidenciaInfraccion(BaseModel):
    tipo: EvidenciaTipo
    url: str
    creada_en: datetime


class Infraccion(BaseModel):
    id: UUID
    numero_boleta: int
    motivo: InfraccionMotivo
    sesion_id: UUID | None = None
    vehiculo_id: UUID | None = None
    placa: str
    controlador_id: UUID
    minutos_excedidos: int
    monto_centavos: int
    cepo: bool
    grua: bool
    estado: InfraccionEstado
    observacion: str | None = None
    evidencia_url: str | None = None
    evidencias: list[EvidenciaInfraccion] = []
    evidencia_completa: bool = False
    vence_plazo_en: datetime
    plazo_vigente: bool
    pagada_en: datetime | None = None
    motivo_estado: str | None = None
    creada_en: datetime


class InfraccionCambioEstado(BaseModel):
    estado: Literal["IMPUGNADA", "REMITIDA_COMISARIA", "ANULADA"]
    motivo: str = Field(min_length=10, max_length=300)


class PaginaInfracciones(BaseModel):
    items: list[Infraccion]
    siguiente_cursor: str | None = None
