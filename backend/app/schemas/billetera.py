"""Espejo de los esquemas del tag `Billetera` en docs/openapi.yaml."""

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, EmailStr, Field

Concepto = Literal["RECARGA", "PARQUEO", "REEMBOLSO", "AJUSTE", "REVERSO", "MULTA"]
Banco = Literal["BANCO_DE_LOJA", "PICHINCHA", "GUAYAQUIL"]
MotivoAcreditacion = Literal[
    "COMPROBANTE_DUPLICADO",
    "ORDEN_NO_ENCONTRADA",
    "ORDEN_EXPIRADA",
    "MONTO_NO_COINCIDE",
    "REMITENTE_NO_AUTORIZADO",
]


class MovimientoBilletera(BaseModel):
    id: UUID
    tipo: Literal["CREDITO", "DEBITO"]
    monto_centavos: int
    saldo_resultante_centavos: int
    concepto: Concepto
    referencia: str | None = None
    creado_en: datetime


class Billetera(BaseModel):
    usuario_id: UUID
    saldo_centavos: int
    actualizado_en: datetime
    ultimos_movimientos: list[MovimientoBilletera]


class PaginaMovimientos(BaseModel):
    items: list[MovimientoBilletera]
    siguiente_cursor: str | None = None


class OrdenRecargaCrear(BaseModel):
    monto_centavos: int = Field(ge=100, le=50000)


class OrdenRecarga(BaseModel):
    id: UUID
    codigo: str
    monto_centavos: int
    estado: Literal["PENDIENTE", "PAGADA", "EXPIRADA", "ANULADA"]
    expira_en: datetime
    creada_en: datetime
    pagada_en: datetime | None = None


class AcreditacionCrear(BaseModel):
    numero_comprobante: str = Field(min_length=1, max_length=64)
    banco: Banco
    remitente: EmailStr
    mensaje_id: str = Field(min_length=1, max_length=255)
    monto_centavos: int = Field(ge=1)
    referencia: str | None = Field(default=None, max_length=64)
    recibido_en: datetime


class AcreditacionResultado(BaseModel):
    aplicada: bool
    motivo: MotivoAcreditacion | None = None
    movimiento_id: UUID | None = None
    orden_id: UUID | None = None
    saldo_centavos: int
