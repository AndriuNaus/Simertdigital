"""Tipos compartidos por los esquemas (docs/openapi.yaml `components`)."""

from typing import Annotated, Literal

from pydantic import Field

Rol = Literal["CONDUCTOR", "CONTROLADOR", "ADMIN", "SERVICIO"]
EstadoFiscal = Literal["ACTIVO", "EN_GRACIA", "VENCIDO", "SIN_SESION"]
MetodoConsulta = Literal["NFC", "CODIGO", "PLACA"]
ZonaCodigo = Literal["A", "B"]

PATRON_IDENTIFICACION = r"^[0-9]{10,13}$"
PATRON_CODIGO_IMPRESO = r"^LJ-[A-Z0-9]{4}-[A-Z0-9]{4}$"
PATRON_PLACA = r"^[A-Z]{3}-[0-9]{3,4}$"

CodigoImpreso = Annotated[str, Field(pattern=PATRON_CODIGO_IMPRESO)]
Identificacion = Annotated[str, Field(pattern=PATRON_IDENTIFICACION)]
