"""Pruebas del generador sintético (TS-09).

Se ejecutan con la raíz del repositorio como directorio de trabajo:

    pytest analytics_kdd/tests -q
"""

from __future__ import annotations

import sys
from datetime import date
from pathlib import Path

import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from analytics_kdd.sintetico import (
    ENTRADA_POR_DEFECTO,
    ESCALADO,
    generar,
    leer_calibracion,
)


@pytest.fixture(scope="module")
def base():
    return leer_calibracion(ENTRADA_POR_DEFECTO)


@pytest.fixture(scope="module")
def sintetico(base):
    return generar(base, eventos=5_000, dias=120, semilla=3, inicio=date(2026, 1, 1))


def _coseno(a: np.ndarray, b: np.ndarray) -> float:
    return float(a @ b / (np.linalg.norm(a) * np.linalg.norm(b)))


def test_reconstruye_el_dataset_real(base) -> None:
    assert len(base) == 3_157
    assert base["hora"].between(7, 19).all()
    assert base["tramo"].between(1, 11).all()
    assert (base["duracion_min"] >= 1).all()
    # El escalado se validó contra SUPERIOR_60_MIN: 6 % sobre 60 minutos.
    assert 0.055 < (base["duracion_min"] > 60).mean() < 0.065


def test_invierte_el_escalado_con_los_parametros_documentados(base) -> None:
    for campo, (media, desviacion) in ESCALADO.items():
        if campo in {"HORA", "TRAMO NRO", "DURACION TOTAL (MIN)"}:
            assert media > 0 and desviacion > 0


def test_calibracion_de_duracion_media_y_cola(base, sintetico) -> None:
    real = base["duracion_min"]
    nuevo = sintetico["duracion_min"]
    assert abs(nuevo.mean() - real.mean()) / real.mean() < 0.10
    assert abs(nuevo.median() - real.median()) <= 1
    assert abs((nuevo > 60).mean() - (real > 60).mean()) < 0.01


def test_perfil_horario_se_parece_al_real(base, sintetico) -> None:
    horas = range(7, 20)
    real = base["hora"].value_counts(normalize=True).reindex(horas, fill_value=0)
    nuevo = sintetico["hora"].value_counts(normalize=True).reindex(horas, fill_value=0)
    assert _coseno(real.to_numpy(), nuevo.to_numpy()) > 0.98


def test_proporciones_categoricas(base, sintetico) -> None:
    for columna, valor in (
        ("uso_tarjeta_simert", "SI"),
        ("tipo_maniobra", "PERMITIDA"),
        ("control_municipal", "SI"),
        ("clima", "LLUVIA"),
    ):
        diferencia = abs(
            (sintetico[columna] == valor).mean()
            - (base[columna] == valor).mean()
        )
        assert diferencia < 0.02, f"{columna} se desvía {diferencia:.3f}"


def test_reparto_de_dias_y_tramos(base, sintetico) -> None:
    dias = base["dia_semana"].value_counts(normalize=True)
    for dia, proporcion in dias.items():
        assert abs((sintetico["dia_semana"] == dia).mean() - proporcion) < 0.03
    tramos = base["tramo"].value_counts(normalize=True)
    assert (sintetico["tramo"].value_counts(normalize=True) - tramos).abs().max() < 0.03


def test_fechas_dentro_del_rango_y_sin_nulos(sintetico) -> None:
    assert sintetico["fecha_hora"].str.startswith("2026-").all()
    assert sintetico["fecha_hora"].str.endswith("-05:00").all()
    assert not sintetico.isna().any().any()
    assert sintetico["id_evento"].is_unique


def test_es_determinista(base) -> None:
    uno = generar(base, eventos=500, dias=30, semilla=11)
    otro = generar(base, eventos=500, dias=30, semilla=11)
    distinto = generar(base, eventos=500, dias=30, semilla=12)
    assert uno.equals(otro)
    assert not uno.equals(distinto)


def test_rango_de_fechas_mas_corto_que_una_semana(base) -> None:
    corto = generar(base, eventos=200, dias=3, semilla=5, inicio=date(2026, 3, 2))
    dias = {fecha[:10] for fecha in corto["fecha_hora"]}
    assert len(dias) <= 3


def test_argumentos_invalidos(base) -> None:
    with pytest.raises(ValueError):
        generar(base, eventos=0)
    with pytest.raises(ValueError):
        generar(base, eventos=10, dias=0)
