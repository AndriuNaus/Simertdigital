"""Reloj del servidor: única fuente de verdad para `vence_en` y estados fiscales.

Todo el código pide la hora con `ahora()`; las pruebas lo sustituyen para
simular el paso del tiempo.
"""

from datetime import UTC, datetime


def ahora() -> datetime:
    return datetime.now(UTC)
