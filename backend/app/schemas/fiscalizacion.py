"""Espejo de los esquemas del tag `Fiscalización` en docs/openapi.yaml."""

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field

from app.schemas.comunes import EstadoFiscal, MetodoConsulta, ZonaCodigo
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
    sesion_id: UUID
    observacion: str | None = Field(default=None, max_length=300)


class Infraccion(BaseModel):
    id: UUID
    sesion_id: UUID
    vehiculo_id: UUID
    placa: str
    controlador_id: UUID
    minutos_excedidos: int
    monto_centavos: int
    cepo: bool
    grua: bool
    estado: Literal["REGISTRADA", "PAGADA", "ANULADA"]
    observacion: str | None = None
    evidencia_url: str | None = None
    creada_en: datetime


class PaginaInfracciones(BaseModel):
    items: list[Infraccion]
    siguiente_cursor: str | None = None
