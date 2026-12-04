"""Estados fiscales y sanciones (MODELO_DATOS.md §4, Ordenanza 050-2022).

Espejo en Python de las funciones SQL `estado_fiscal` y `sugerir_infraccion`.
"""

import math
from dataclasses import dataclass
from datetime import datetime, timedelta

GRACIA = timedelta(minutes=15)


def estado_fiscal(
    estado_sesion: str | None, vence_en: datetime | None, ahora: datetime
) -> str:
    if estado_sesion is None or vence_en is None or estado_sesion != "ACTIVA":
        return "SIN_SESION"
    if ahora < vence_en:
        return "ACTIVO"
    if ahora < vence_en + GRACIA:
        return "EN_GRACIA"
    return "VENCIDO"


def minutos_excedidos(vence_en: datetime, ahora: datetime) -> int:
    """Minutos iniciados después de `vence_en` (0 si aún no vence)."""
    return max(0, math.ceil((ahora - vence_en).total_seconds() / 60))


@dataclass(frozen=True)
class Sancion:
    minutos_excedidos: int
    monto_centavos: int
    cepo: bool
    grua: bool


_TABLA = (
    (16, 30, 300, False, False),
    (31, 60, 500, True, False),
    (61, 120, 1000, True, False),
    (121, None, 4000, True, True),
)


def sugerir_infraccion(minutos: int) -> Sancion | None:
    for desde, hasta, monto, cepo, grua in _TABLA:
        if minutos >= desde and (hasta is None or minutos <= hasta):
            return Sancion(minutos, monto, cepo, grua)
    return None
