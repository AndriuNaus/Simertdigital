"""Pruebas unitarias de las reglas puras de cobro y fiscalización."""

from datetime import UTC, datetime, timedelta

from app.domain.fiscal import estado_fiscal, minutos_excedidos, sugerir_infraccion
from app.domain.tarifas import liquidar, monto_reserva

INICIO = datetime(2026, 12, 3, 14, 0, tzinfo=UTC)
ZONA_A = {"tarifa_bloque_centavos": 25, "bloque_minutos": 30, "maximo_minutos": 120}


def _liquidar(minutos: float, **zona):
    zona = zona or ZONA_A
    return liquidar(
        INICIO,
        INICIO + timedelta(minutes=minutos),
        reservado_centavos=monto_reserva(**zona),
        **zona,
    )


def test_reserva_es_el_costo_maximo_de_cada_zona():
    assert monto_reserva(**ZONA_A) == 100
    assert monto_reserva(25, 60, 180) == 75


def test_una_sesion_corta_cobra_un_bloque_completo():
    resultado = _liquidar(3)
    assert (resultado.bloques, resultado.cobrado_centavos) == (1, 25)
    assert resultado.reembolso_centavos == 75


def test_cobra_bloques_iniciados_y_reembolsa_el_resto():
    resultado = _liquidar(40)
    assert resultado.cobrado_centavos == 50
    assert resultado.reembolso_centavos == 50


def test_nunca_cobra_mas_que_la_reserva():
    resultado = _liquidar(500)
    assert resultado.cobrado_centavos == 100
    assert resultado.reembolso_centavos == 0


def test_zona_b_usa_bloques_de_una_hora():
    resultado = _liquidar(
        61, tarifa_bloque_centavos=25, bloque_minutos=60, maximo_minutos=180
    )
    assert resultado.cobrado_centavos == 50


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
