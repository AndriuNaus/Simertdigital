"""Estados fiscales y sanciones (MODELO_DATOS.md §4, Ordenanza 050-2022).

Espejo en Python de las funciones SQL `estado_fiscal` y `sugerir_infraccion`.
"""

import math
from dataclasses import dataclass
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

ZONA_LOCAL = ZoneInfo("America/Guayaquil")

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


# --- Reglamento SIMERT (Resolución 33-A-2025) ---------------------------------
DIAS_HABILES_PLAZO = 10
EXONERACION_DISCAPACIDAD_MAXIMO_MINUTOS = 120


def fin_de_plazo(notificada_en: datetime, zona_local=ZONA_LOCAL) -> datetime:
    """Fin del término de 10 días para impugnar o pagar (Art. 15, 16 y 17).

    El COA computa los términos en días hábiles: se cuentan 10 días de lunes a
    viernes desde el día siguiente a la notificación (hora de Loja) y el plazo
    vence al terminar el décimo. Los feriados no se descuentan (pendiente de un
    calendario oficial).
    """
    dia = notificada_en.astimezone(zona_local).date()
    contados = 0
    while contados < DIAS_HABILES_PLAZO:
        dia += timedelta(days=1)
        if dia.weekday() < 5:
            contados += 1
    siguiente = dia + timedelta(days=1)
    return datetime(siguiente.year, siguiente.month, siguiente.day, tzinfo=zona_local)


def exoneracion_vigente(tipo: str | None, vigente_hasta, hoy) -> str:
    """Exoneración que aplica hoy (`NINGUNA` si no tiene o ya caducó)."""
    if not tipo or tipo == "NINGUNA":
        return "NINGUNA"
    if vigente_hasta is not None and vigente_hasta < hoy:
        return "NINGUNA"
    return tipo


def maximo_con_exoneracion(maximo_zona: int, exoneracion: str) -> int:
    """Disp. Gral. Quinta: con discapacidad el máximo es 2 horas."""
    if exoneracion == "DISCAPACIDAD":
        return min(maximo_zona, EXONERACION_DISCAPACIDAD_MAXIMO_MINUTOS)
    return maximo_zona
