"""Espejo de los esquemas del tag `Auth` en docs/openapi.yaml."""

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, EmailStr, Field, model_validator

from app.schemas.comunes import Identificacion, Rol


class Usuario(BaseModel):
    id: UUID
    identificacion: str
    nombres: str
    apellidos: str
    email: str | None = None
    rol: Rol
    activo: bool
    creado_en: datetime


class LoginSolicitud(BaseModel):
    identificacion: Identificacion
    contrasena: str = Field(min_length=8)


class RegistroSolicitud(BaseModel):
    identificacion: Identificacion
    nombres: str = Field(min_length=1, max_length=80)
    apellidos: str = Field(min_length=1, max_length=80)
    email: EmailStr | None = None
    contrasena: str = Field(min_length=8)


class RecuperacionSolicitud(BaseModel):
    identificacion: Identificacion | None = None
    email: EmailStr | None = None

    @model_validator(mode="after")
    def exactamente_uno(self) -> "RecuperacionSolicitud":
        if (self.identificacion is None) == (self.email is None):
            raise ValueError("Envía la identificación o el correo, no ambos.")
        return self


class RecuperacionConfirmar(BaseModel):
    token: str = Field(min_length=32)
    contrasena_nueva: str = Field(min_length=8)


class RefreshSolicitud(BaseModel):
    refresh_token: str


class SesionAuth(BaseModel):
    access_token: str
    refresh_token: str
    token_type: Literal["Bearer"] = "Bearer"
    expira_en: datetime
    usuario: Usuario
