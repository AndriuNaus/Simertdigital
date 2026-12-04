"""Reglas puras de cobro (ADR-0008, MODELO_DATOS.md §5 "Liquidación")."""

import math
from dataclasses import dataclass
from datetime import datetime


def monto_reserva(
    tarifa_bloque_centavos: int, bloque_minutos: int, maximo_minutos: int
) -> int:
    """Costo del máximo continuo de la zona (A: 4 × 25 = 100, B: 3 × 25 = 75)."""
    return tarifa_bloque_centavos * (maximo_minutos // bloque_minutos)


@dataclass(frozen=True)
class Liquidacion:
    bloques: int
    cobrado_centavos: int
    reembolso_centavos: int


def liquidar(
    inicio_en: datetime,
    fin_en: datetime,
    *,
    tarifa_bloque_centavos: int,
    bloque_minutos: int,
    maximo_minutos: int,
    reservado_centavos: int,
) -> Liquidacion:
    """Cobra los bloques iniciados (mínimo 1, máximo los de la reserva)."""
    minutos = math.ceil(max(0.0, (fin_en - inicio_en).total_seconds()) / 60)
    maximo_bloques = maximo_minutos // bloque_minutos
    bloques = max(1, min(math.ceil(minutos / bloque_minutos), maximo_bloques))
    cobrado = bloques * tarifa_bloque_centavos
    return Liquidacion(bloques, cobrado, reservado_centavos - cobrado)
