"""Pruebas unitarias de las reglas puras de cobro y fiscalización."""

from datetime import UTC, date, datetime, timedelta

from app.domain.fiscal import (
    ZONA_LOCAL,
    estado_fiscal,
    exoneracion_vigente,
    fin_de_plazo,
    maximo_con_exoneracion,
    minutos_excedidos,
    sugerir_infraccion,
)
from app.domain.tarifas import costo_fracciones, liquidar, monto_reserva

INICIO = datetime(2026, 12, 3, 14, 0, tzinfo=UTC)
# Reglamento SIMERT (Res. 33-A-2025, Art. 12): fracciones de 12,5 ¢.
ZONA_A = {"tarifa_hora_centavos": 50, "bloque_minutos": 15, "maximo_minutos": 120}
ZONA_B = {"tarifa_hora_centavos": 25, "bloque_minutos": 30, "maximo_minutos": 180}


def _liquidar(minutos: float, reservado: int | None = None, **zona):
    zona = zona or ZONA_A
    return liquidar(
        INICIO,
        INICIO + timedelta(minutes=minutos),
        reservado_centavos=monto_reserva(**zona) if reservado is None else reservado,
        **zona,
    )


def test_reserva_es_el_costo_maximo_de_cada_zona():
    assert monto_reserva(**ZONA_A) == 100
    assert monto_reserva(**ZONA_B) == 75


def test_fracciones_de_la_tarjeta_redondean_al_centavo_superior():
    assert [costo_fracciones(n, 50, 15) for n in range(1, 9)] == [
        13,
        25,
        38,
        50,
        63,
        75,
        88,
        100,
    ]


def test_una_sesion_corta_cobra_una_fraccion():
    resultado = _liquidar(3)
    assert (resultado.bloques, resultado.cobrado_centavos) == (1, 13)
    assert resultado.reembolso_centavos == 87


def test_cobra_fracciones_iniciadas_y_reembolsa_el_resto():
    resultado = _liquidar(40)
    assert (resultado.bloques, resultado.cobrado_centavos) == (3, 38)
    assert resultado.reembolso_centavos == 62


def test_nunca_cobra_mas_que_la_reserva():
    resultado = _liquidar(500)
    assert resultado.cobrado_centavos == 100
    assert resultado.reembolso_centavos == 0


def test_zona_b_usa_fracciones_de_media_hora():
    assert _liquidar(20, **ZONA_B).cobrado_centavos == 13
    assert _liquidar(61, **ZONA_B).cobrado_centavos == 38


def test_sesion_anterior_con_bloques_de_25_cobra_igual():
    viejo = {"tarifa_hora_centavos": 50, "bloque_minutos": 30, "maximo_minutos": 120}
    assert _liquidar(40, **viejo).cobrado_centavos == 50


def test_sesion_exonerada_no_cobra():
    resultado = _liquidar(90, reservado=0)
    assert (resultado.cobrado_centavos, resultado.reembolso_centavos) == (0, 0)


def test_plazo_de_diez_dias_habiles():
    # Jueves 3/12/2026 14:00 UTC (09:00 en Loja) → vence al terminar el
    # jueves 17/12 (10 días hábiles), es decir el viernes 18/12 00:00 de Loja.
    fin = fin_de_plazo(INICIO)
    assert fin.astimezone(ZONA_LOCAL).isoformat() == "2026-12-18T00:00:00-05:00"
    # Notificada un viernes en la noche: cuenta desde el lunes.
    viernes = datetime(2026, 12, 5, 2, 0, tzinfo=UTC)  # vie 4/12 21:00 Loja
    assert fin_de_plazo(viernes).astimezone(ZONA_LOCAL).day == 19


def test_exoneraciones():
    hoy = date(2026, 12, 3)
    assert exoneracion_vigente("DISCAPACIDAD", None, hoy) == "DISCAPACIDAD"
    assert exoneracion_vigente("ELECTRICO", date(2026, 12, 2), hoy) == "NINGUNA"
    assert exoneracion_vigente("NINGUNA", None, hoy) == "NINGUNA"
    assert maximo_con_exoneracion(180, "DISCAPACIDAD") == 120
    assert maximo_con_exoneracion(180, "ELECTRICO") == 180


def test_estados_fiscales_segun_el_reloj():
    vence = INICIO + timedelta(minutes=120)
    assert estado_fiscal("ACTIVA", vence, vence - timedelta(seconds=1)) == "ACTIVO"
    assert estado_fiscal("ACTIVA", vence, vence) == "EN_GRACIA"
    assert estado_fiscal("ACTIVA", vence, vence + timedelta(minutes=15)) == "VENCIDO"
    assert estado_fiscal("FINALIZADA", vence, vence) == "SIN_SESION"
    assert estado_fiscal(None, None, vence) == "SIN_SESION"


def test_tabla_de_sanciones_de_la_ordenanza():
    assert sugerir_infraccion(15) is None
    assert sugerir_infraccion(16).monto_centavos == 300
    assert sugerir_infraccion(45).cepo is True
    assert sugerir_infraccion(90).monto_centavos == 1000
    grave = sugerir_infraccion(121)
    assert (grave.monto_centavos, grave.grua) == (4000, True)


def test_minutos_excedidos_cuenta_minutos_iniciados():
    vence = INICIO
    assert minutos_excedidos(vence, vence - timedelta(minutes=5)) == 0
    assert minutos_excedidos(vence, vence + timedelta(minutes=15, seconds=1)) == 16
