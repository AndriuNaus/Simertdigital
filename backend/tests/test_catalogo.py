"""Catálogo público de zonas y tramos (semilla de 0008_seeds.sql)."""


async def test_zonas_con_tarifas_de_la_ordenanza(cliente):
    respuesta = await cliente.get("/v1/zonas")
    zonas = {z["codigo"]: z for z in respuesta.json()["items"]}
    assert zonas["A"]["tarifa_hora_centavos"] == 50
    assert zonas["A"]["maximo_minutos"] == 120
    assert zonas["B"]["bloque_minutos"] == 60
    assert zonas["B"]["maximo_minutos"] == 180


async def test_tramos_de_la_zona_a_con_geocerca(cliente):
    respuesta = await cliente.get("/v1/zonas/A/tramos")
    tramos = respuesta.json()["items"]
    assert len(tramos) == 11
    assert tramos[0]["geom"]["type"] == "LineString"
    assert tramos[0]["geocerca"]["type"] == "Polygon"


async def test_zona_inexistente_es_404(cliente):
    respuesta = await cliente.get("/v1/zonas/C/tramos")
    assert respuesta.status_code == 404
