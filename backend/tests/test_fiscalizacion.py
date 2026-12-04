"""RF-04: consulta del controlador, verificaciones, turno e infracciones."""

import uuid
from datetime import timedelta

from tests.conftest import (
    cabecera,
    conductor_listo,
    crear_usuario_rol,
    iniciar_parqueo,
    nueva_clave,
)

PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 64


async def _escenario(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    sesion = (await iniciar_parqueo(cliente, token, vehiculo["id"])).json()
    controlador = await crear_usuario_rol(cliente, "CONTROLADOR", "0200000001")
    return token, vehiculo, sesion, controlador["access_token"]


async def _consultar(cliente, token, **params):
    return await cliente.get(
        "/v1/fiscalizacion/consulta", headers=cabecera(token), params=params
    )


async def test_estados_fiscales_con_el_reloj_del_servidor(cliente):
    _, _, sesion, agente = await _escenario(cliente)

    activo = await _consultar(cliente, agente, nfc_uid="04a2:7b9c:11:60:80")
    assert activo.status_code == 200, activo.text
    cuerpo = activo.json()
    assert cuerpo["consultado_por"] == "NFC"
    assert cuerpo["estado_fiscal"] == "ACTIVO"
    assert cuerpo["vehiculo"]["placa"] == "PBX-1234"
    assert cuerpo["sesion"]["id"] == sesion["id"]
    assert cuerpo["infraccion_sugerida"] is None

    cliente.reloj.avanzar(minutes=125)
    gracia = await _consultar(cliente, agente, codigo_impreso="LJ-7F3K-92QD")
    assert gracia.json()["estado_fiscal"] == "EN_GRACIA"

    cliente.reloj.avanzar(minutes=40)  # 45 min después de vencer
    vencido = (await _consultar(cliente, agente, placa="pbx-1234")).json()
    assert vencido["estado_fiscal"] == "VENCIDO"
    assert vencido["minutos_excedidos"] == 45
    assert vencido["infraccion_sugerida"] == {
        "minutos_excedidos": 45,
        "monto_centavos": 500,
        "cepo": True,
        "grua": False,
    }


async def test_vehiculo_sin_sesion_y_no_encontrado(cliente):
    _, _, sesion, agente = await _escenario(cliente)
    conductor = await conductor_listo(
        cliente,
        identificacion="1100000003",
        placa="LBA-0002",
        uid="AB01",
        codigo="LJ-0000-0001",
    )
    sin = await _consultar(cliente, agente, placa="LBA-0002")
    assert sin.json()["estado_fiscal"] == "SIN_SESION"
    assert sin.json()["sesion"] is None
    assert conductor  # el vehículo existe pero no parqueó

    no = await _consultar(cliente, agente, placa="XYZ-0000")
    assert no.status_code == 404
    assert no.json()["error"]["detalle"] == {"placa": "XYZ-0000"}


async def test_consulta_exige_exactamente_un_criterio_y_rol(cliente):
    conductor, _, _, agente = await _escenario(cliente)
    dos = await _consultar(cliente, agente, placa="PBX-1234", nfc_uid="X")
    assert dos.status_code == 422
    ninguno = await _consultar(cliente, agente)
    assert ninguno.status_code == 422
    prohibido = await _consultar(cliente, conductor, placa="PBX-1234")
    assert prohibido.status_code == 403
    assert prohibido.json()["error"]["detalle"] == {"rol_actual": "CONDUCTOR"}


async def test_resumen_y_lista_de_verificaciones(cliente):
    _, _, _, agente = await _escenario(cliente)
    ahora = cliente.reloj.actual
    async with cliente.bd.begin() as conexion:
        await conexion.exec_driver_sql(
            "INSERT INTO turnos_controlador"
            " (controlador_id, zona_id, inicio_en, fin_en)"
            " SELECT u.id, z.id, $1, $2 FROM usuarios u, zonas z"
            " WHERE u.identificacion = '0200000001' AND z.codigo = 'A'",
            (ahora - timedelta(hours=1), ahora + timedelta(hours=7)),
        )
    await _consultar(cliente, agente, placa="PBX-1234")
    await _consultar(cliente, agente, nfc_uid="04A2:7B9C:11:60:80")
    cliente.reloj.avanzar(minutes=130)
    await _consultar(cliente, agente, placa="PBX-1234")

    resumen = (
        await cliente.get("/v1/fiscalizacion/resumen", headers=cabecera(agente))
    ).json()
    assert resumen["turno"]["zona_codigo"] == "A"
    assert resumen["turno"]["zona_nombre"] == "Centro Histórico"
    assert resumen["verificados"] == 3
    assert resumen["por_estado"] == {
        "ACTIVO": 2,
        "EN_GRACIA": 1,
        "VENCIDO": 0,
        "SIN_SESION": 0,
    }

    lista = (
        await cliente.get(
            "/v1/fiscalizacion/verificaciones?limite=2", headers=cabecera(agente)
        )
    ).json()
    assert [v["estado_fiscal"] for v in lista["items"]] == ["EN_GRACIA", "ACTIVO"]
    assert lista["items"][0]["tramo_nombre"].startswith("Tramo 01")
    assert lista["siguiente_cursor"]


async def test_resumen_sin_turno_cuenta_desde_medianoche_de_loja(cliente):
    _, _, _, agente = await _escenario(cliente)
    resumen = (
        await cliente.get("/v1/fiscalizacion/resumen", headers=cabecera(agente))
    ).json()
    assert resumen["turno"] is None
    assert resumen["desde_en"].endswith("-05:00") or "T05:00:00" in resumen["desde_en"]


async def test_registra_infraccion_solo_si_esta_vencida_y_una_vez(cliente):
    _, vehiculo, sesion, agente = await _escenario(cliente)
    cuerpo = {"sesion_id": sesion["id"], "observacion": "Sin conductor en el tramo"}

    temprano = await cliente.post(
        "/v1/fiscalizacion/infracciones", headers=cabecera(agente), json=cuerpo
    )
    assert temprano.status_code == 422

    cliente.reloj.avanzar(minutes=120 + 20)
    creada = await cliente.post(
        "/v1/fiscalizacion/infracciones", headers=cabecera(agente), json=cuerpo
    )
    assert creada.status_code == 201, creada.text
    infraccion = creada.json()
    assert infraccion["monto_centavos"] == 300
    assert infraccion["placa"] == vehiculo["placa"]
    assert infraccion["evidencia_url"] is None

    repetida = await cliente.post(
        "/v1/fiscalizacion/infracciones", headers=cabecera(agente), json=cuerpo
    )
    assert repetida.status_code == 409
    assert repetida.json()["error"]["codigo"] == "INFRACCION_DUPLICADA"

    lista = (
        await cliente.get("/v1/fiscalizacion/infracciones", headers=cabecera(agente))
    ).json()
    assert [i["id"] for i in lista["items"]] == [infraccion["id"]]

    inexistente = await cliente.post(
        "/v1/fiscalizacion/infracciones",
        headers=cabecera(agente),
        json={"sesion_id": str(uuid.uuid4())},
    )
    assert inexistente.status_code == 404


async def test_evidencia_con_url_firmada(cliente):
    _, _, sesion, agente = await _escenario(cliente)
    cliente.reloj.avanzar(minutes=140)
    infraccion = (
        await cliente.post(
            "/v1/fiscalizacion/infracciones",
            headers=cabecera(agente),
            json={"sesion_id": sesion["id"]},
        )
    ).json()
    ruta = f"/v1/fiscalizacion/infracciones/{infraccion['id']}/evidencia"

    texto = await cliente.post(
        ruta,
        headers=cabecera(agente),
        files={"foto": ("a.txt", b"hola", "text/plain")},
    )
    assert texto.status_code == 422

    grande = await cliente.post(
        ruta,
        headers=cabecera(agente),
        files={"foto": ("a.png", PNG + b"0" * (5 * 1024 * 1024), "image/png")},
    )
    assert grande.status_code == 413

    subida = await cliente.post(
        ruta, headers=cabecera(agente), files={"foto": ("a.png", PNG, "image/png")}
    )
    assert subida.status_code == 200, subida.text
    url = subida.json()["evidencia_url"]
    assert "/v1/evidencias/" in url and "firma=" in url

    otra = await cliente.post(
        ruta, headers=cabecera(agente), files={"foto": ("a.png", PNG, "image/png")}
    )
    assert otra.status_code == 409

    camino = url[url.index("/v1/") :]
    foto = await cliente.get(camino)
    assert foto.status_code == 200
    assert foto.content == PNG
    assert foto.headers["content-type"] == "image/png"

    alterada = await cliente.get(camino[:-4] + "0000")
    assert alterada.status_code == 403
    cliente.reloj.avanzar(minutes=16)
    vencida = await cliente.get(camino)
    assert vencida.status_code == 403


async def test_otro_controlador_no_adjunta_evidencia(cliente):
    _, _, sesion, agente = await _escenario(cliente)
    cliente.reloj.avanzar(minutes=140)
    infraccion = (
        await cliente.post(
            "/v1/fiscalizacion/infracciones",
            headers=cabecera(agente),
            json={"sesion_id": sesion["id"]},
        )
    ).json()
    otro = (await crear_usuario_rol(cliente, "CONTROLADOR", "0200000002"))[
        "access_token"
    ]
    respuesta = await cliente.post(
        f"/v1/fiscalizacion/infracciones/{infraccion['id']}/evidencia",
        headers=cabecera(otro),
        files={"foto": ("a.png", PNG, "image/png")},
    )
    assert respuesta.status_code == 403


async def test_finalizar_tarde_cobra_como_maximo_la_reserva(cliente):
    token, _, sesion, _ = await _escenario(cliente)
    cliente.reloj.avanzar(hours=5)
    final = await cliente.post(
        f"/v1/parqueos/{sesion['id']}/finalizar", headers=cabecera(token, nueva_clave())
    )
    assert final.json()["monto_cobrado_centavos"] == 100
    assert final.json()["reembolso_centavos"] == 0
