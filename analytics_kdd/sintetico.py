"""Generador de datos sintéticos del SIMERT (TS-09).

Toma como calibración el dataset real del levantamiento de la calle 18 de
Noviembre (`dataset_preprocesado_ml.csv`, 3,157 registros) y produce una serie
de eventos con la misma estructura y las mismas distribuciones, repartida en
el rango de fechas que se pida.

El muestreo es un *bootstrap* por filas: cada evento sintético copia una
observación real completa (duración, hora, tramo, día de la semana, uso de
tarjeta, clima, motivo, etc.). Eso conserva las correlaciones del levantamiento
—por ejemplo, que las maniobras permitidas usen tarjeta y las de doble fila
no— en lugar de sortear cada columna por separado.

Las columnas numéricas del CSV vienen estandarizadas (`StandardScaler`). Los
parámetros `ESCALADO` invierten esa transformación; se obtuvieron ajustando los
valores a la rejilla de enteros (las tres variables son conteos: hora, número
de tramo y minutos) y cuadran con `SUPERIOR_60_MIN`: el 6 % de las observaciones
supera los 60 minutos.

Uso:

    python -m analytics_kdd.sintetico --eventos 50000 --dias 365 --semilla 42
"""

from __future__ import annotations

import argparse
import json
from datetime import date, timedelta, timezone
from pathlib import Path

import numpy as np
import pandas as pd

RAIZ = Path(__file__).resolve().parent
ENTRADA_POR_DEFECTO = RAIZ / "dataset_preprocesado_ml.csv"
SALIDA_POR_DEFECTO = RAIZ / "dataset_sintetico.csv"

# Campos socio-técnicos del levantamiento: nombre original → columna normalizada.
CAMPOS_CATEGORICOS = {
    "CALLE SECUNDARIA 1": "calle_secundaria_1",
    "CALLE SECUNDARIA 2": "calle_secundaria_2",
    "DIA DE OBSERVACION": "dia_semana",
    "CLIMA": "clima",
    "ESTACIONAMIENTO REGULADO": "estacionamiento_regulado",
    "NIVEL DE OCUPACION": "nivel_ocupacion",
    "FLUJO VEHICULAR": "flujo_vehicular",
    "VEHICULO": "vehiculo",
    "USO APARENTE": "uso_aparente",
    "TIPO DE MANIOBRA": "tipo_maniobra",
    "USO DE LUCES DE PARQUEO": "uso_luces_parqueo",
    "USO DE TARJETA SIMERT": "uso_tarjeta_simert",
    "UBICACION EN DOBLE FILA": "ubicacion_doble_fila",
    "TIPO DE ZONA PROHIBIDA": "tipo_zona_prohibida",
    "MOTIVO": "motivo",
    "GENERA CONGESTION": "genera_congestion",
    "AFECTA CIRCULACION PEATONAL": "afecta_circulacion_peatonal",
    "AFECTA AL TRANSPORTE PUBLICO": "afecta_transporte_publico",
    "CONTROL MUNICIPAL": "control_municipal",
    "CONTROL DE TRANSITO": "control_transito",
}

# (media, desviación) del StandardScaler que se aplicó a cada conteo.
ESCALADO = {
    "HORA": (13.50, 3.401),
    "TRAMO NRO": (6.30, 3.374),
    "DURACION TOTAL (MIN)": (14.878, 30.78),
}

DIAS_SEMANA = {
    "LUNES": 0,
    "MARTES": 1,
    "MIERCOLES": 2,
    "JUEVES": 3,
    "VIERNES": 4,
    "SABADO": 5,
    "DOMINGO": 6,
}

# Las 11 cuadras de la 18 de Noviembre sembradas en database/migrations/0008.
TRAMOS = {n: f"Tramo {n:02d} — 18 de Noviembre" for n in range(1, 12)}

ZONA_HORARIA_LOJA = timezone(timedelta(hours=-5))


def invertir_escalado(serie: pd.Series, campo: str) -> np.ndarray:
    media, desviacion = ESCALADO[campo]
    return np.rint(serie.to_numpy() * desviacion + media).astype(int)


def leer_calibracion(ruta: Path = ENTRADA_POR_DEFECTO) -> pd.DataFrame:
    """Reconstruye los valores originales a partir de la matriz codificada.

    Cada fila del CSV trae exactamente un `1` por campo categórico, así que se
    recupera el valor con `argmax`. Las tres numéricas se des-escalan con
    `ESCALADO`.
    """
    marco = pd.read_csv(ruta)
    base = pd.DataFrame(index=marco.index)
    for original, columna in CAMPOS_CATEGORICOS.items():
        prefijo = f"cat__{original}_"
        columnas = [c for c in marco.columns if c.startswith(prefijo)]
        if not columnas:
            raise ValueError(f"El CSV no tiene columnas para {original!r}.")
        valores = [c[len(prefijo) :].strip() for c in columnas]
        elegidos = marco[columnas].to_numpy().argmax(axis=1)
        base[columna] = [valores[i] for i in elegidos]
    for campo in ESCALADO:
        nombre = {"HORA": "hora", "TRAMO NRO": "tramo"}.get(
            campo, "duracion_min"
        )
        base[nombre] = invertir_escalado(marco[f"num__{campo}"], campo)
    if (base["duracion_min"] < 1).any() or (base["hora"] > 23).any():
        raise ValueError("La inversión del escalado produjo valores imposibles.")
    return base


def _fechas_por_dia(inicio: date, dias: int) -> dict[int, list[date]]:
    fechas = [inicio + timedelta(days=i) for i in range(dias)]
    por_dia: dict[int, list[date]] = {d: [] for d in range(7)}
    for fecha in fechas:
        por_dia[fecha.weekday()].append(fecha)
    for dia, lista in por_dia.items():
        if not lista:  # menos días que una semana: se usa cualquier fecha
            por_dia[dia] = fechas
    return por_dia


def generar(
    base: pd.DataFrame,
    *,
    eventos: int = 50_000,
    dias: int = 365,
    semilla: int = 42,
    inicio: date | None = None,
) -> pd.DataFrame:
    """Genera `eventos` registros con las distribuciones del dataset real."""
    if eventos <= 0 or dias <= 0:
        raise ValueError("`eventos` y `dias` deben ser positivos.")
    generador = np.random.default_rng(semilla)
    inicio = inicio or date(2026, 1, 1)

    indices = generador.integers(0, len(base), eventos)
    muestra = base.iloc[indices].reset_index(drop=True)

    por_dia = _fechas_por_dia(inicio, dias)
    fechas = []
    for nombre in muestra["dia_semana"]:
        opciones = por_dia[DIAS_SEMANA.get(nombre, 0)]
        fechas.append(opciones[int(generador.integers(0, len(opciones)))])

    hora = muestra["hora"].to_numpy()
    minuto = generador.integers(0, 60, eventos)
    segundo = generador.integers(0, 60, eventos)
    marca = (
        pd.to_datetime(pd.Series(fechas))
        + pd.to_timedelta(hora, unit="h")
        + pd.to_timedelta(minuto, unit="m")
        + pd.to_timedelta(segundo, unit="s")
    ).dt.tz_localize(ZONA_HORARIA_LOJA)

    salida = pd.DataFrame(
        {
            "id_evento": [f"EVT-{i:06d}" for i in range(1, eventos + 1)],
            "fecha_hora": marca.dt.strftime("%Y-%m-%dT%H:%M:%S-05:00"),
            "hora": hora,
            "dia_semana": muestra["dia_semana"],
            "tramo": muestra["tramo"],
            "tramo_nombre": [TRAMOS.get(n, f"Tramo {n:02d}") for n in muestra["tramo"]],
            "duracion_min": muestra["duracion_min"],
            "tipo_maniobra": muestra["tipo_maniobra"],
            "uso_tarjeta_simert": muestra["uso_tarjeta_simert"],
            "vehiculo": muestra["vehiculo"],
            "motivo": muestra["motivo"],
            "nivel_ocupacion": muestra["nivel_ocupacion"],
            "flujo_vehicular": muestra["flujo_vehicular"],
            "clima": muestra["clima"],
            "control_municipal": muestra["control_municipal"],
        }
    )
    return salida.sort_values("fecha_hora", ignore_index=True)


def resumen(base: pd.DataFrame, sintetico: pd.DataFrame) -> dict:
    """Métricas para comparar la calibración real vs. sintética."""

    def perfil(marco: pd.DataFrame, duracion: str) -> dict:
        horas = marco["hora"].value_counts(normalize=True).sort_index()
        return {
            "eventos": len(marco),
            "duracion_media": round(float(marco[duracion].mean()), 2),
            "duracion_mediana": float(marco[duracion].median()),
            "porcentaje_mas_60_min": round(
                float((marco[duracion] > 60).mean() * 100), 2
            ),
            "tarjeta_si": round(
                float((marco["uso_tarjeta_simert"] == "SI").mean() * 100), 2
            ),
            "permitidas": round(
                float((marco["tipo_maniobra"] == "PERMITIDA").mean() * 100), 2
            ),
            "horas": {int(h): round(float(p), 4) for h, p in horas.items()},
        }

    return {
        "real": perfil(base, "duracion_min"),
        "sintetico": perfil(sintetico, "duracion_min"),
    }


def main() -> None:
    analizador = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    analizador.add_argument("--eventos", type=int, default=50_000)
    analizador.add_argument("--dias", type=int, default=365)
    analizador.add_argument("--semilla", type=int, default=42)
    analizador.add_argument("--inicio", type=date.fromisoformat, default=date(2026, 1, 1))
    analizador.add_argument("--entrada", type=Path, default=ENTRADA_POR_DEFECTO)
    analizador.add_argument("--salida", type=Path, default=SALIDA_POR_DEFECTO)
    argumentos = analizador.parse_args()

    base = leer_calibracion(argumentos.entrada)
    sintetico = generar(
        base,
        eventos=argumentos.eventos,
        dias=argumentos.dias,
        semilla=argumentos.semilla,
        inicio=argumentos.inicio,
    )
    argumentos.salida.parent.mkdir(parents=True, exist_ok=True)
    sintetico.to_csv(argumentos.salida, index=False)
    metricas = resumen(base, sintetico)
    metricas["salida"] = str(argumentos.salida)
    metricas["rango"] = [
        sintetico["fecha_hora"].min(),
        sintetico["fecha_hora"].max(),
    ]
    print(json.dumps(metricas, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
