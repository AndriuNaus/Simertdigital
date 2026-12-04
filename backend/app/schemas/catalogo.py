"""Espejo de los esquemas del tag `Catálogo` en docs/openapi.yaml."""

from uuid import UUID

from pydantic import BaseModel

from app.schemas.comunes import ZonaCodigo


class Zona(BaseModel):
    id: UUID
    codigo: ZonaCodigo
    nombre: str
    tarifa_hora_centavos: int
    tarifa_bloque_centavos: int
    bloque_minutos: int
    maximo_minutos: int
    gracia_minutos: int


class ListaZonas(BaseModel):
    items: list[Zona]


class Tramo(BaseModel):
    id: UUID
    zona_codigo: ZonaCodigo
    nombre: str
    desde_calle: str | None = None
    hasta_calle: str | None = None
    capacidad_cajones: int
    longitud_m: float | None = None
    geom: dict | None = None
    geocerca: dict


class ListaTramos(BaseModel):
    items: list[Tramo]
