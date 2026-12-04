"""RF-01: registro del vehículo y vinculación única del sticker NFC."""

from tests.conftest import (
    cabecera,
    crear_usuario_rol,
    registrar_conductor,
    vehiculo_con_nfc,
)


async def test_registra_vehiculo_y_vincula_sticker(cliente):
    token = (await registrar_conductor(cliente))["access_token"]
    vehiculo = await vehiculo_con_nfc(cliente, token)

    lista = await cliente.get("/v1/vehiculos", headers=cabecera(token))
    assert lista.status_code == 200
    items = lista.json()["items"]
    assert [v["placa"] for v in items] == ["PBX-1234"]
    assert items[0]["nfc"]["estado"] == "ACTIVO"
    assert items[0]["nfc"]["codigo_impreso"] == "LJ-7F3K-92QD"

    detalle = await cliente.get(
        f"/v1/vehiculos/{vehiculo['id']}", headers=cabecera(token)
    )
    assert detalle.json()["nfc"]["uid"] == "04A2:7B9C:11:60:80"


async def test_placa_se_normaliza_y_no_se_repite(cliente):
    token = (await registrar_conductor(cliente))["access_token"]
    cuerpo = {"placa": "pbx-1234", "marca": "Kia", "modelo": "Rio"}
    primero = await cliente.post("/v1/vehiculos", headers=cabecera(token), json=cuerpo)
    assert primero.json()["placa"] == "PBX-1234"
    segundo = await cliente.post("/v1/vehiculos", headers=cabecera(token), json=cuerpo)
    assert segundo.status_code == 409
    assert segundo.json()["error"]["codigo"] == "PLACA_YA_REGISTRADA"


async def test_placa_con_formato_invalido_es_422(cliente):
    token = (await registrar_conductor(cliente))["access_token"]
    respuesta = await cliente.post(
        "/v1/vehiculos",
        headers=cabecera(token),
        json={"placa": "12-ABCD", "marca": "Kia", "modelo": "Rio"},
    )
    assert respuesta.status_code == 422


async def test_vehiculo_no_admite_un_segundo_sticker(cliente):
    token = (await registrar_conductor(cliente))["access_token"]
    vehiculo = await vehiculo_con_nfc(cliente, token)
    respuesta = await cliente.post(
        f"/v1/vehiculos/{vehiculo['id']}/nfc",
        headers=cabecera(token),
        json={"uid": "FFFF", "codigo_impreso": "LJ-AAAA-BBBB"},
    )
    assert respuesta.status_code == 409
    assert respuesta.json()["error"]["codigo"] == "NFC_YA_VINCULADO"


async def test_sticker_no_se_reutiliza_en_otro_vehiculo(cliente):
    token = (await registrar_conductor(cliente))["access_token"]
    await vehiculo_con_nfc(cliente, token)
    otro = await cliente.post(
        "/v1/vehiculos",
        headers=cabecera(token),
        json={"placa": "LBA-0001", "marca": "Kia", "modelo": "Rio"},
    )
    for cuerpo in (
        {"uid": "04a2:7b9c:11:60:80", "codigo_impreso": "LJ-ZZZZ-0000"},
        {"uid": "NUEVO", "codigo_impreso": "LJ-7F3K-92QD"},
    ):
        respuesta = await cliente.post(
            f"/v1/vehiculos/{otro.json()['id']}/nfc",
            headers=cabecera(token),
            json=cuerpo,
        )
        assert respuesta.status_code == 409


async def test_otro_conductor_no_puede_ver_ni_vincular(cliente):
    duenio = (await registrar_conductor(cliente))["access_token"]
    vehiculo = await cliente.post(
        "/v1/vehiculos",
        headers=cabecera(duenio),
        json={"placa": "PBX-1234", "marca": "Kia", "modelo": "Rio"},
    )
    ajeno = (await registrar_conductor(cliente, identificacion="1100000001"))[
        "access_token"
    ]
    ruta = f"/v1/vehiculos/{vehiculo.json()['id']}"
    assert (await cliente.get(ruta, headers=cabecera(ajeno))).status_code == 403
    vincular = await cliente.post(
        ruta + "/nfc",
        headers=cabecera(ajeno),
        json={"uid": "AA", "codigo_impreso": "LJ-AAAA-BBBB"},
    )
    assert vincular.status_code == 403


async def test_solo_admin_revoca_y_el_uid_revocado_no_vuelve_a_servir(cliente):
    token = (await registrar_conductor(cliente))["access_token"]
    vehiculo = await vehiculo_con_nfc(cliente, token)
    ruta = f"/v1/vehiculos/{vehiculo['id']}/nfc"
    motivo = {"motivo": "Parabrisas reemplazado por choque"}

    conductor = await cliente.request(
        "DELETE", ruta, headers=cabecera(token), json=motivo
    )
    assert conductor.status_code == 403

    admin = await crear_usuario_rol(cliente, "ADMIN", "0100000001")
    revocado = await cliente.request(
        "DELETE", ruta, headers=cabecera(admin["access_token"]), json=motivo
    )
    assert revocado.status_code == 200
    assert revocado.json()["estado"] == "REVOCADO"
    assert revocado.json()["motivo_revocacion"] == motivo["motivo"]

    reuso = await cliente.post(
        ruta,
        headers=cabecera(token),
        json={"uid": "04A2:7B9C:11:60:80", "codigo_impreso": "LJ-7F3K-92QD"},
    )
    assert reuso.status_code == 409
    nuevo = await cliente.post(
        ruta,
        headers=cabecera(token),
        json={"uid": "0B11", "codigo_impreso": "LJ-7F3K-92QD"},
    )
    assert nuevo.status_code == 201
