"""RF-02 y RF-05: inicio por geocerca, reserva, liquidación e idempotencia."""

import asyncio

from tests.conftest import (
    FUERA,
    cabecera,
    conductor_listo,
    iniciar_parqueo,
    nueva_clave,
    registrar_conductor,
)


async def _saldo(cliente, token) -> int:
    return (await cliente.get("/v1/billetera", headers=cabecera(token))).json()[
        "saldo_centavos"
    ]


async def test_inicia_sesion_dentro_de_la_geocerca_y_reserva_el_maximo(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    respuesta = await iniciar_parqueo(cliente, token, vehiculo["id"])
    assert respuesta.status_code == 201, respuesta.text
    sesion = respuesta.json()
    assert sesion["estado"] == "ACTIVA"
    assert sesion["estado_fiscal"] == "ACTIVO"
    assert sesion["zona_codigo"] == "A"
    assert sesion["placa"] == "PBX-1234"
    assert sesion["monto_reservado_centavos"] == 100
    assert sesion["minutos_restantes"] == 120
    assert sesion["vence_en"].endswith("Z")
    assert await _saldo(cliente, token) == 400

    vigente = await cliente.get("/v1/parqueos/activo", headers=cabecera(token))
    assert vigente.json()["sesion"]["id"] == sesion["id"]


async def test_fuera_de_geocerca_informa_la_distancia(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    respuesta = await iniciar_parqueo(cliente, token, vehiculo["id"], punto=FUERA)
    assert respuesta.status_code == 422
    error = respuesta.json()["error"]
    assert error["codigo"] == "FUERA_DE_GEOCERCA"
    assert error["detalle"]["distancia_m"] > 15
    assert await _saldo(cliente, token) == 500


async def test_gps_impreciso_no_cobra(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    respuesta = await cliente.post(
        "/v1/parqueos",
        headers=cabecera(token, nueva_clave()),
        json={
            "vehiculo_id": vehiculo["id"],
            "latitud": -3.9943,
            "longitud": -79.204318,
            "precision_m": 28,
        },
    )
    assert respuesta.status_code == 422
    assert respuesta.json()["error"]["codigo"] == "GPS_IMPRECISO"


async def test_saldo_insuficiente(cliente):
    token, _, vehiculo = await conductor_listo(cliente, saldo=50)
    respuesta = await iniciar_parqueo(cliente, token, vehiculo["id"])
    assert respuesta.status_code == 422
    error = respuesta.json()["error"]
    assert error["codigo"] == "SALDO_INSUFICIENTE"
    assert error["detalle"] == {"requerido_centavos": 100, "saldo_centavos": 50}


async def test_vehiculo_sin_sticker_no_puede_parquear(cliente):
    token = (await registrar_conductor(cliente))["access_token"]
    vehiculo = await cliente.post(
        "/v1/vehiculos",
        headers=cabecera(token),
        json={"placa": "PBX-1234", "marca": "Kia", "modelo": "Rio"},
    )
    respuesta = await iniciar_parqueo(cliente, token, vehiculo.json()["id"])
    assert respuesta.status_code == 422
    assert respuesta.json()["error"]["codigo"] == "VEHICULO_SIN_NFC"


async def test_falta_idempotency_key_es_422(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    respuesta = await cliente.post(
        "/v1/parqueos",
        headers=cabecera(token),
        json={"vehiculo_id": vehiculo["id"], "latitud": -3.9943, "longitud": -79.2043},
    )
    assert respuesta.status_code == 422


async def test_misma_clave_devuelve_la_misma_respuesta_sin_doble_debito(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    clave = nueva_clave()
    primera = await iniciar_parqueo(cliente, token, vehiculo["id"], clave=clave)
    segunda = await iniciar_parqueo(cliente, token, vehiculo["id"], clave=clave)
    assert segunda.status_code == 201
    assert segunda.json() == primera.json()
    assert await _saldo(cliente, token) == 400

    distinta = await cliente.post(
        "/v1/parqueos",
        headers=cabecera(token, clave),
        json={
            "vehiculo_id": vehiculo["id"],
            "latitud": -3.9944,
            "longitud": -79.204318,
        },
    )
    assert distinta.status_code == 409
    assert distinta.json()["error"]["codigo"] == "IDEMPOTENCIA_CONFLICTO"


async def test_no_permite_dos_sesiones_activas(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    primera = await iniciar_parqueo(cliente, token, vehiculo["id"])
    segunda = await iniciar_parqueo(cliente, token, vehiculo["id"])
    assert segunda.status_code == 409
    error = segunda.json()["error"]
    assert error["codigo"] == "SESION_ACTIVA_EXISTENTE"
    assert error["detalle"]["sesion_id"] == primera.json()["id"]


async def test_peticiones_concurrentes_crean_una_sola_sesion(cliente):
    token, _, vehiculo = await conductor_listo(cliente, saldo=2000)
    respuestas = await asyncio.gather(
        *(iniciar_parqueo(cliente, token, vehiculo["id"]) for _ in range(10))
    )
    codigos = sorted(r.status_code for r in respuestas)
    assert codigos.count(201) == 1
    assert set(codigos) <= {201, 409}
    assert await _saldo(cliente, token) == 1900


async def test_finalizar_cobra_lo_usado_y_reembolsa_el_resto(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    sesion = (await iniciar_parqueo(cliente, token, vehiculo["id"])).json()
    cliente.reloj.avanzar(minutes=40)
    clave = nueva_clave()
    ruta = f"/v1/parqueos/{sesion['id']}/finalizar"
    final = await cliente.post(ruta, headers=cabecera(token, clave))
    assert final.status_code == 200, final.text
    cuerpo = final.json()
    assert cuerpo["estado"] == "FINALIZADA"
    assert cuerpo["estado_fiscal"] == "SIN_SESION"
    # 40 min en Zona A = 3 fracciones de 15 min = 37,5 ¢ → 38 ¢ (Art. 12).
    assert cuerpo["monto_cobrado_centavos"] == 38
    assert cuerpo["reembolso_centavos"] == 62
    assert cuerpo["minutos_transcurridos"] == 40
    assert await _saldo(cliente, token) == 462

    # Reintento con otra clave: mismo resultado, sin reembolsar dos veces.
    cliente.reloj.avanzar(minutes=30)
    otra = await cliente.post(ruta, headers=cabecera(token, nueva_clave()))
    assert otra.status_code == 200
    assert otra.json()["monto_cobrado_centavos"] == 38
    assert await _saldo(cliente, token) == 462

    movimientos = await cliente.get(
        "/v1/billetera/movimientos", headers=cabecera(token)
    )
    conceptos = [m["concepto"] for m in movimientos.json()["items"]]
    assert conceptos == ["REEMBOLSO", "PARQUEO", "AJUSTE"]

    vigente = await cliente.get("/v1/parqueos/activo", headers=cabecera(token))
    assert vigente.json()["sesion"] is None


async def test_sesion_ajena_no_se_ve_ni_se_finaliza(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    sesion = (await iniciar_parqueo(cliente, token, vehiculo["id"])).json()
    ajeno = (await registrar_conductor(cliente, identificacion="1100000002"))[
        "access_token"
    ]
    ruta = f"/v1/parqueos/{sesion['id']}"
    assert (await cliente.get(ruta, headers=cabecera(ajeno))).status_code == 404
    final = await cliente.post(
        ruta + "/finalizar", headers=cabecera(ajeno, nueva_clave())
    )
    assert final.status_code == 404
