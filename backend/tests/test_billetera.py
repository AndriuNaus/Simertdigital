"""RF-03 y RNF-02: órdenes de recarga y acreditación sin doble abono."""

import asyncio

from tests.conftest import cabecera, crear_usuario_rol, nueva_clave, registrar_conductor


async def _orden(cliente, token, monto=500):
    respuesta = await cliente.post(
        "/v1/billetera/recargas",
        headers=cabecera(token),
        json={"monto_centavos": monto},
    )
    assert respuesta.status_code == 201, respuesta.text
    return respuesta.json()


def _comprobante(orden, numero="00123456789", **cambios):
    cuerpo = {
        "numero_comprobante": numero,
        "banco": "BANCO_DE_LOJA",
        "remitente": "notificaciones@bancodeloja.fin.ec",
        "mensaje_id": f"<{numero}@mail.bancodeloja.fin.ec>",
        "monto_centavos": orden["monto_centavos"],
        "referencia": orden["codigo"],
        "recibido_en": "2026-12-03T14:05:00Z",
    }
    cuerpo.update(cambios)
    return cuerpo


async def _acreditar(cliente, token, cuerpo, clave=None):
    return await cliente.post(
        "/v1/billetera/acreditaciones",
        headers=cabecera(token, clave or nueva_clave()),
        json=cuerpo,
    )


async def _preparar(cliente):
    conductor = (await registrar_conductor(cliente))["access_token"]
    servicio = (await crear_usuario_rol(cliente, "SERVICIO", "0999999999"))[
        "access_token"
    ]
    return conductor, servicio


async def test_orden_de_recarga_con_codigo_y_una_sola_pendiente(cliente):
    token, _ = await _preparar(cliente)
    orden = await _orden(cliente, token)
    assert orden["estado"] == "PENDIENTE"
    assert orden["codigo"].startswith("SIM-") and len(orden["codigo"]) == 8

    segunda = await cliente.post(
        "/v1/billetera/recargas", headers=cabecera(token), json={"monto_centavos": 300}
    )
    assert segunda.status_code == 409
    assert segunda.json()["error"]["detalle"]["codigo"] == orden["codigo"]

    fuera_de_rango = await cliente.post(
        "/v1/billetera/recargas", headers=cabecera(token), json={"monto_centavos": 50}
    )
    assert fuera_de_rango.status_code == 422


async def test_orden_vence_a_las_24_horas(cliente):
    token, _ = await _preparar(cliente)
    orden = await _orden(cliente, token)
    cliente.reloj.avanzar(hours=24, seconds=1)
    consulta = await cliente.get(
        f"/v1/billetera/recargas/{orden['id']}", headers=cabecera(token)
    )
    assert consulta.json()["estado"] == "EXPIRADA"
    assert (await _orden(cliente, token, 300))["estado"] == "PENDIENTE"


async def test_acreditacion_suma_saldo_una_sola_vez(cliente):
    token, servicio = await _preparar(cliente)
    orden = await _orden(cliente, token)
    cliente.reloj.avanzar(minutes=5)
    cuerpo = _comprobante(orden, recibido_en=cliente.reloj.actual.isoformat())

    aplicada = await _acreditar(cliente, servicio, cuerpo)
    assert aplicada.status_code == 200, aplicada.text
    assert aplicada.json()["aplicada"] is True
    assert aplicada.json()["saldo_centavos"] == 500

    duplicada = await _acreditar(cliente, servicio, cuerpo)
    assert duplicada.json() == {
        "aplicada": False,
        "motivo": "COMPROBANTE_DUPLICADO",
        "movimiento_id": None,
        "orden_id": orden["id"],
        "saldo_centavos": 500,
    }
    consulta = await cliente.get(
        f"/v1/billetera/recargas/{orden['id']}", headers=cabecera(token)
    )
    assert consulta.json()["estado"] == "PAGADA"
    billetera = await cliente.get("/v1/billetera", headers=cabecera(token))
    assert billetera.json()["saldo_centavos"] == 500
    assert billetera.json()["ultimos_movimientos"][0]["referencia"] == orden["codigo"]


async def test_comprobantes_concurrentes_no_acreditan_dos_veces(cliente):
    token, servicio = await _preparar(cliente)
    orden = await _orden(cliente, token)
    cuerpo = _comprobante(orden, recibido_en=cliente.reloj.actual.isoformat())
    respuestas = await asyncio.gather(
        *(_acreditar(cliente, servicio, cuerpo) for _ in range(8))
    )
    assert [r.status_code for r in respuestas] == [200] * 8
    assert sum(r.json()["aplicada"] for r in respuestas) == 1
    billetera = await cliente.get("/v1/billetera", headers=cabecera(token))
    assert billetera.json()["saldo_centavos"] == 500


async def test_rechaza_remitente_monto_y_orden_inexistente(cliente):
    token, servicio = await _preparar(cliente)
    orden = await _orden(cliente, token)
    ahora = cliente.reloj.actual.isoformat()
    casos = {
        "REMITENTE_NO_AUTORIZADO": _comprobante(
            orden,
            "1",
            remitente="alertas@bancodeloja.fin.ec.falso.com",
            recibido_en=ahora,
        ),
        "MONTO_NO_COINCIDE": _comprobante(
            orden, "2", monto_centavos=499, recibido_en=ahora
        ),
        "ORDEN_NO_ENCONTRADA": _comprobante(
            orden, "3", referencia="SIM-ZZZZ", recibido_en=ahora
        ),
    }
    for motivo, cuerpo in casos.items():
        respuesta = await _acreditar(cliente, servicio, cuerpo)
        assert respuesta.json()["aplicada"] is False
        assert respuesta.json()["motivo"] == motivo


async def test_pago_recibido_despues_de_expirar_no_se_acredita(cliente):
    token, servicio = await _preparar(cliente)
    orden = await _orden(cliente, token)
    cliente.reloj.avanzar(hours=25)
    cuerpo = _comprobante(orden, recibido_en=cliente.reloj.actual.isoformat())
    respuesta = await _acreditar(cliente, servicio, cuerpo)
    assert respuesta.json()["motivo"] == "ORDEN_EXPIRADA"


async def test_solo_el_servicio_acredita(cliente):
    token, _ = await _preparar(cliente)
    orden = await _orden(cliente, token)
    respuesta = await _acreditar(cliente, token, _comprobante(orden))
    assert respuesta.status_code == 403


async def test_idempotencia_de_acreditacion(cliente):
    token, servicio = await _preparar(cliente)
    orden = await _orden(cliente, token)
    clave = nueva_clave()
    cuerpo = _comprobante(orden, recibido_en=cliente.reloj.actual.isoformat())
    primera = await _acreditar(cliente, servicio, cuerpo, clave)
    segunda = await _acreditar(cliente, servicio, cuerpo, clave)
    assert segunda.json() == primera.json()
    otra = await _acreditar(
        cliente, servicio, {**cuerpo, "numero_comprobante": "9"}, clave
    )
    assert otra.status_code == 409


async def test_movimientos_paginados_por_cursor(cliente):
    from tests.conftest import dar_saldo

    auth = await registrar_conductor(cliente)
    for monto in (100, 200, 300):
        await dar_saldo(cliente, auth["usuario"]["id"], monto)
    token = auth["access_token"]
    pagina = await cliente.get(
        "/v1/billetera/movimientos?limite=2", headers=cabecera(token)
    )
    cuerpo = pagina.json()
    assert len(cuerpo["items"]) == 2 and cuerpo["siguiente_cursor"]
    resto = await cliente.get(
        f"/v1/billetera/movimientos?limite=2&cursor={cuerpo['siguiente_cursor']}",
        headers=cabecera(token),
    )
    vistos = {m["id"] for m in cuerpo["items"]} | {
        m["id"] for m in resto.json()["items"]
    }
    assert len(vistos) == 3
    assert resto.json()["siguiente_cursor"] is None
