"""Validación del monto en el script de acreditación manual (ADR-0012)."""

import argparse

import pytest

from app.scripts.administracion import _centavos


@pytest.mark.parametrize(
    ("texto", "esperado"),
    [("5", 500), ("5.00", 500), ("0.25", 25), ("2,50", 250), ("500.00", 50000)],
)
def test_monto_valido(texto: str, esperado: int) -> None:
    assert _centavos(texto) == esperado


@pytest.mark.parametrize("texto", ["0", "-1", "0.001", "500.01", "abc", ""])
def test_monto_invalido(texto: str) -> None:
    with pytest.raises(argparse.ArgumentTypeError):
        _centavos(texto)
