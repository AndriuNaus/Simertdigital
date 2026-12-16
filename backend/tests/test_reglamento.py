"""TS-19: Reglamento SIMERT (Resolución 33-A-2025) en la API."""

from datetime import timedelta

from tests.conftest import (
    cabecera,
    conductor_listo,
    crear_usuario_rol,
    dar_saldo,
    iniciar_parqueo,
    nueva_clave,
    registrar_conductor,
)

PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 64
INFRACCIONES = "/v1/fiscalizacion/infracciones"


async def _agente(cliente, identificacion="0200000001") -> str:
    return (await crear_usuario_rol(cliente, "CONTROLADOR", identificacion))[
        "access_token"
    ]


async def _admin(cliente) -> str:
    return (await crear_usuario_rol(cliente, "ADMIN", "0300000001"))["access_token"]


async def _sin_registro(cliente, agente, placa, **extra):
    return await cliente.post(
        INFRACCIONES,
        headers=cabecera(agente),
        json={"motivo": "SIN_REGISTRO", "placa": placa, **extra},
    )


async def _foto(cliente, agente, infraccion_id, tipo):
    return await cliente.post(
        f"{INFRACCIONES}/{infraccion_id}/evidencia",
        headers=cabecera(agente),
        data={"tipo": tipo},
        files={"foto": ("a.png", PNG, "image/png")},
    )


async def _saldo(cliente, token) -> int:
    billetera = await cliente.get("/v1/billetera", headers=cabecera(token))
    return billetera.json()["saldo_centavos"]


# --- Art. 6, 14 y 19: infracción sin sesión ---------------------------------
async def test_multa_por_no_registrar_a_placa_fuera_de_la_app(cliente):
    agente = await _agente(cliente)
    creada = await _sin_registro(cliente, agente, "lbc-0999", observacion="Sin pago")
    assert creada.status_code == 201, creada.text
    boleta = creada.json()
    assert boleta["motivo"] == "SIN_REGISTRO"
    assert boleta["placa"] == "LBC-0999"
    assert boleta["vehiculo_id"] is None and boleta["sesion_id"] is None
    assert boleta["monto_centavos"] == 300  # PROVISIONAL (Ordenanza 050-2022)
    assert boleta["minutos_excedidos"] == 0
    assert boleta["numero_boleta"] > 0
    assert boleta["plazo_vigente"] is True
    assert boleta["evidencia_completa"] is False

    repetida = await _sin_registro(cliente, agente, "LBC-0999")
    assert repetida.status_code == 409
    assert repetida.json()["error"]["codigo"] == "INFRACCION_DUPLICADA"

    sin_placa = await cliente.post(
        INFRACCIONES, headers=cabecera(agente), json={"motivo": "SIN_REGISTRO"}
    )
    assert sin_placa.status_code == 422


async def test_sin_registro_rechaza_vehiculo_con_sesion(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    await iniciar_parqueo(cliente, token, vehiculo["id"])
    agente = await _agente(cliente)
    respuesta = await _sin_registro(cliente, agente, vehiculo["placa"])
    assert respuesta.status_code == 422


async def test_sin_registro_a_vehiculo_registrado_va_al_propietario(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    agente = await _agente(cliente)
    boleta = (await _sin_registro(cliente, agente, vehiculo["placa"])).json()
    assert boleta["vehiculo_id"] == vehiculo["id"]
    propias = await cliente.get(
        "/v1/infracciones", headers=cabecera(token), params={"placa": "PBX-1234"}
    )
    assert [i["id"] for i in propias.json()["items"]] == [boleta["id"]]


# --- Art. 14: tres fotos ------------------------------------------------------
async def test_tres_fotos_obligatorias_por_boleta(cliente):
    agente = await _agente(cliente)
    boleta = (await _sin_registro(cliente, agente, "LBC-0999")).json()
    for tipo in ("INCUMPLIMIENTO", "VEHICULO"):
        assert (await _foto(cliente, agente, boleta["id"], tipo)).status_code == 200
    repetida = await _foto(cliente, agente, boleta["id"], "VEHICULO")
    assert repetida.status_code == 409
    final = await _foto(cliente, agente, boleta["id"], "BOLETA_FIJADA")
    cuerpo = final.json()
    assert cuerpo["evidencia_completa"] is True
    assert {e["tipo"] for e in cuerpo["evidencias"]} == {
        "INCUMPLIMIENTO",
        "VEHICULO",
        "BOLETA_FIJADA",
    }
    assert cuerpo["evidencia_url"]  # compatibilidad con v1.2.0

    url = next(e["url"] for e in cuerpo["evidencias"] if e["tipo"] == "VEHICULO")
    foto = await cliente.get(url[url.index("/v1/") :])
    assert foto.status_code == 200 and foto.content == PNG
    # La firma incluye el tipo: no sirve para otra foto.
    cambiada = url[url.index("/v1/") :].replace("VEHICULO", "BOLETA_FIJADA")
    assert (await cliente.get(cambiada)).status_code == 403

    tipo_invalido = await _foto(cliente, agente, boleta["id"], "SELFIE")
    assert tipo_invalido.status_code == 422


# --- Art. 8-9 y Disp. Gral. Quinta: exoneraciones ---------------------------
async def test_vehiculo_electrico_parquea_gratis(cliente):
    token, _, vehiculo = await conductor_listo(cliente, saldo=0)
    admin = await _admin(cliente)
    ruta = f"/v1/admin/vehiculos/{vehiculo['id']}/exoneracion"

    prohibido = await cliente.put(
        ruta, headers=cabecera(token), json={"tipo": "ELECTRICO"}
    )
    assert prohibido.status_code == 403

    asignada = await cliente.put(
        ruta, headers=cabecera(admin), json={"tipo": "ELECTRICO"}
    )
    assert asignada.status_code == 200, asignada.text
    assert asignada.json()["exoneracion"]["vigente"] is True

    sesion = await iniciar_parqueo(cliente, token, vehiculo["id"])
    assert sesion.status_code == 201, sesion.text
    assert sesion.json()["monto_reservado_centavos"] == 0
    assert sesion.json()["exoneracion"] == "ELECTRICO"
    cliente.reloj.avanzar(minutes=50)
    final = await cliente.post(
        f"/v1/parqueos/{sesion.json()['id']}/finalizar",
        headers=cabecera(token, nueva_clave()),
    )
    assert final.json()["monto_cobrado_centavos"] == 0
    assert await _saldo(cliente, token) == 0


async def test_discapacidad_exige_salvoconducto_y_se_puede_revocar(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    admin = await _admin(cliente)
    ruta = f"/v1/admin/vehiculos/{vehiculo['id']}/exoneracion"

    incompleta = await cliente.put(
        ruta, headers=cabecera(admin), json={"tipo": "DISCAPACIDAD"}
    )
    assert incompleta.status_code == 422

    ok = await cliente.put(
        ruta,
        headers=cabecera(admin),
        json={
            "tipo": "DISCAPACIDAD",
            "salvoconducto_codigo": "DMTT-2026-0042",
            "beneficiario": "María Jaramillo",
        },
    )
    assert ok.status_code == 200, ok.text

    agente = await _agente(cliente)
    consulta = await cliente.get(
        "/v1/fiscalizacion/consulta",
        headers=cabecera(agente),
        params={"placa": "PBX-1234"},
    )
    exoneracion = consulta.json()["vehiculo"]["exoneracion"]
    assert exoneracion["beneficiario"] == "María Jaramillo"
    # Art. 8: el salvoconducto surte el mismo efecto que el registro.
    exonerado = await _sin_registro(cliente, agente, "PBX-1234")
    assert exonerado.status_code == 422
    assert exonerado.json()["error"]["codigo"] == "VEHICULO_EXONERADO"

    sesion = (await iniciar_parqueo(cliente, token, vehiculo["id"])).json()
    assert sesion["maximo_minutos"] == 120
    assert sesion["monto_reservado_centavos"] == 0
    assert await _saldo(cliente, token) == 500

    revocada = await cliente.post(
        ruta + "/revocar",
        headers=cabecera(admin),
        json={"motivo": "Uso por una persona no autorizada (Art. 9)."},
    )
    assert revocada.status_code == 200
    assert revocada.json()["exoneracion"] is None


async def test_exoneracion_caducada_cobra_normal(cliente):
    token, _, vehiculo = await conductor_listo(cliente)
    admin = await _admin(cliente)
    ayer = (cliente.reloj.actual - timedelta(days=2)).date().isoformat()
    await cliente.put(
        f"/v1/admin/vehiculos/{vehiculo['id']}/exoneracion",
        headers=cabecera(admin),
        json={"tipo": "ELECTRICO", "vigente_hasta": ayer},
    )
    sesion = (await iniciar_parqueo(cliente, token, vehiculo["id"])).json()
    assert sesion["exoneracion"] == "NINGUNA"
    assert sesion["monto_reservado_centavos"] == 100


# --- Art. 11: consulta por placa ---------------------------------------------
async def test_consulta_por_placa_oculta_detalles_a_terceros(cliente):
    _, _, vehiculo = await conductor_listo(cliente)
    agente = await _agente(cliente)
    boleta = (
        await _sin_registro(cliente, agente, vehiculo["placa"], observacion="Nota")
    ).json()
    await _foto(cliente, agente, boleta["id"], "INCUMPLIMIENTO")

    otro = (await registrar_conductor(cliente, identificacion="1100000009"))[
        "access_token"
    ]
    ajena = await cliente.get(
        "/v1/infracciones", headers=cabecera(otro), params={"placa": "PBX-1234"}
    )
    item = ajena.json()["items"][0]
    assert item["numero_boleta"] == boleta["numero_boleta"]
    assert item["evidencias"] == [] and item["evidencia_url"] is None
    assert item["observacion"] is None

    invalida = await cliente.get(
        "/v1/infracciones", headers=cabecera(otro), params={"placa": "123"}
    )
    assert invalida.status_code == 422


# --- Art. 15-17: pago voluntario y estados ----------------------------------
async def test_pago_voluntario_desde_la_billetera(cliente):
    token, _, vehiculo = await conductor_listo(cliente, saldo=500)
    agente = await _agente(cliente)
    boleta = (await _sin_registro(cliente, agente, vehiculo["placa"])).json()
    ruta = f"/v1/infracciones/{boleta['id']}/pago"

    otro = (await registrar_conductor(cliente, identificacion="1100000009"))[
        "access_token"
    ]
    ajeno = await cliente.post(ruta, headers=cabecera(otro, nueva_clave()))
    assert ajeno.status_code == 403

    clave = nueva_clave()
    pagada = await cliente.post(ruta, headers=cabecera(token, clave))
    assert pagada.status_code == 200, pagada.text
    assert pagada.json()["estado"] == "PAGADA"
    assert pagada.json()["pagada_en"]
    assert await _saldo(cliente, token) == 200
    # Misma clave: misma respuesta sin cobrar de nuevo.
    repetida = await cliente.post(ruta, headers=cabecera(token, clave))
    assert repetida.json() == pagada.json()
    assert await _saldo(cliente, token) == 200
    otra = await cliente.post(ruta, headers=cabecera(token, nueva_clave()))
    assert otra.status_code == 409

    movimientos = await cliente.get(
        "/v1/billetera/movimientos", headers=cabecera(token)
    )
    assert movimientos.json()["items"][0]["concepto"] == "MULTA"


async def test_pago_fuera_de_plazo_y_flujo_de_estados(cliente):
    token, auth, vehiculo = await conductor_listo(cliente, saldo=0)
    agente = await _agente(cliente)
    admin = await _admin(cliente)
    boleta = (await _sin_registro(cliente, agente, vehiculo["placa"])).json()
    ruta_pago = f"/v1/infracciones/{boleta['id']}/pago"
    ruta_estado = f"/v1/admin/infracciones/{boleta['id']}/estado"
    motivo = {"motivo": "Informe de la Administración SIMERT."}

    sin_saldo = await cliente.post(ruta_pago, headers=cabecera(token, nueva_clave()))
    assert sin_saldo.json()["error"]["codigo"] == "SALDO_INSUFICIENTE"

    temprano = await cliente.post(
        ruta_estado,
        headers=cabecera(admin),
        json={"estado": "REMITIDA_COMISARIA", **motivo},
    )
    assert temprano.status_code == 409

    # Pasan los 10 días hábiles (los tokens de prueba duran 7 días, así que se
    # mueve el plazo en la base en lugar del reloj).
    async with cliente.bd.begin() as conexion:
        await conexion.exec_driver_sql(
            "UPDATE infracciones SET vence_plazo_en = $1 WHERE placa = $2",
            (cliente.reloj.actual - timedelta(minutes=1), vehiculo["placa"]),
        )
    await dar_saldo(cliente, auth["usuario"]["id"], 500)
    tarde = await cliente.post(ruta_pago, headers=cabecera(token, nueva_clave()))
    assert tarde.status_code == 422
    assert tarde.json()["error"]["codigo"] == "PLAZO_VENCIDO"

    impugnada = await cliente.post(
        ruta_estado, headers=cabecera(admin), json={"estado": "IMPUGNADA", **motivo}
    )
    assert impugnada.status_code == 200
    assert impugnada.json()["motivo_estado"] == motivo["motivo"]
    # Art. 17 num. 4: impugnada, se puede pagar antes de la resolución.
    pagada = await cliente.post(ruta_pago, headers=cabecera(token, nueva_clave()))
    assert pagada.status_code == 200
    anular = await cliente.post(
        ruta_estado, headers=cabecera(admin), json={"estado": "ANULADA", **motivo}
    )
    assert anular.status_code == 409
