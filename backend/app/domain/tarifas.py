"""Reglas puras de cobro (ADR-0008, ADR-0013, MODELO_DATOS.md §5 "Liquidación").

Reglamento SIMERT (Resolución 33-A-2025, Art. 12): la tarjeta de $1,50 se
divide en 12 fracciones de 12,5 ¢. En Zona A cada fracción dura 15 min y en
Zona B 30 min. Como el dinero se guarda en centavos enteros, el total de N
fracciones se calcula con la tarifa por hora y se redondea hacia arriba una
sola vez: 1 → 13 ¢, 2 → 25 ¢, 3 → 38 ¢, 4 → 50 ¢ … 8 → 100 ¢.
"""

import math
from dataclasses import dataclass
from datetime import datetime


def costo_fracciones(
    fracciones: int, tarifa_hora_centavos: int, bloque_minutos: int
) -> int:
    """Precio de `fracciones` fracciones, redondeado al centavo superior."""
    return -(-fracciones * tarifa_hora_centavos * bloque_minutos // 60)


def monto_reserva(
    tarifa_hora_centavos: int, bloque_minutos: int, maximo_minutos: int
) -> int:
    """Costo del máximo continuo de la zona (A: 8 fracciones = 100, B: 6 = 75)."""
    return costo_fracciones(
        maximo_minutos // bloque_minutos, tarifa_hora_centavos, bloque_minutos
    )


@dataclass(frozen=True)
class Liquidacion:
    bloques: int
    cobrado_centavos: int
    reembolso_centavos: int


def liquidar(
    inicio_en: datetime,
    fin_en: datetime,
    *,
    tarifa_hora_centavos: int,
    bloque_minutos: int,
    maximo_minutos: int,
    reservado_centavos: int,
) -> Liquidacion:
    """Cobra las fracciones iniciadas (mínimo 1, máximo las de la reserva).

    Una sesión exonerada (`reservado_centavos == 0`) no cobra nada.
    """
    minutos = math.ceil(max(0.0, (fin_en - inicio_en).total_seconds()) / 60)
    maximo_bloques = maximo_minutos // bloque_minutos
    bloques = max(1, min(math.ceil(minutos / bloque_minutos), maximo_bloques))
    cobrado = min(
        costo_fracciones(bloques, tarifa_hora_centavos, bloque_minutos),
        reservado_centavos,
    )
    return Liquidacion(bloques, cobrado, reservado_centavos - cobrado)
