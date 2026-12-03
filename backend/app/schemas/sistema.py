"""Espejo de `components.schemas.Salud` en docs/openapi.yaml."""

from datetime import datetime
from typing import Literal

from pydantic import BaseModel


class Salud(BaseModel):
    estado: Literal["ok", "degradado"]
    version: str
    ahora: datetime
    base_datos: Literal["ok", "error"] | None = None
