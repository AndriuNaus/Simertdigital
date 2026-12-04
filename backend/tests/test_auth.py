"""RF-01 (cuenta), ADR-0010 y ADR-0011."""

from app.services import correo
from tests.conftest import CONTRASENA, cabecera, crear_usuario_rol, registrar_conductor


async def test_registro_crea_conductor_con_billetera_y_tokens(cliente):
    auth = await registrar_conductor(cliente)
    assert auth["token_type"] == "Bearer"
    assert auth["usuario"]["rol"] == "CONDUCTOR"
    assert auth["expira_en"].endswith("Z")

    me = await cliente.get("/v1/auth/me", headers=cabecera(auth["access_token"]))
    assert me.status_code == 200
    assert me.json()["identificacion"] == "1104567890"

    billetera = await cliente.get(
        "/v1/billetera", headers=cabecera(auth["access_token"])
    )
    assert billetera.json()["saldo_centavos"] == 0


async def test_no_permite_registrar_la_misma_cedula(cliente):
    await registrar_conductor(cliente)
    respuesta = await cliente.post(
        "/v1/auth/registro",
        json={
            "identificacion": "1104567890",
            "nombres": "Otro",
            "apellidos": "Conductor",
            "contrasena": CONTRASENA,
        },
    )
    assert respuesta.status_code == 409
    error = respuesta.json()["error"]
    assert error["codigo"] == "USUARIO_YA_REGISTRADO"
    assert error["detalle"] == {"campo": "identificacion"}


async def test_login_con_contrasena_incorrecta_es_401(cliente):
    await registrar_conductor(cliente)
    respuesta = await cliente.post(
        "/v1/auth/login",
        json={"identificacion": "1104567890", "contrasena": "malamala1"},
    )
    assert respuesta.status_code == 401
    assert respuesta.json()["error"]["codigo"] == "NO_AUTENTICADO"


async def test_campos_invalidos_devuelven_422(cliente):
    respuesta = await cliente.post(
        "/v1/auth/login", json={"identificacion": "abc", "contrasena": "x"}
    )
    assert respuesta.status_code == 422
    assert respuesta.json()["error"]["codigo"] == "VALIDACION_INVALIDA"


async def test_json_mal_formado_devuelve_400(cliente):
    respuesta = await cliente.post(
        "/v1/auth/login",
        content=b"{no es json",
        headers={"Content-Type": "application/json"},
    )
    assert respuesta.status_code == 400


async def test_sin_token_es_401_y_token_vencido_tambien(cliente, monkeypatch):
    from app.core.config import obtener_configuracion

    monkeypatch.setattr(obtener_configuracion(), "access_minutos", 15)
    assert (await cliente.get("/v1/auth/me")).status_code == 401
    auth = await registrar_conductor(cliente)
    cliente.reloj.avanzar(minutes=16)
    respuesta = await cliente.get("/v1/auth/me", headers=cabecera(auth["access_token"]))
    assert respuesta.status_code == 401


async def test_refresh_entrega_un_par_nuevo(cliente):
    auth = await registrar_conductor(cliente)
    cliente.reloj.avanzar(minutes=20)
    respuesta = await cliente.post(
        "/v1/auth/refresh", json={"refresh_token": auth["refresh_token"]}
    )
    assert respuesta.status_code == 200
    assert (
        await cliente.get(
            "/v1/auth/me", headers=cabecera(respuesta.json()["access_token"])
        )
    ).status_code == 200
    # Un access token no sirve como refresh.
    otra = await cliente.post(
        "/v1/auth/refresh", json={"refresh_token": auth["access_token"]}
    )
    assert otra.status_code == 401


async def test_recuperacion_cambia_la_contrasena_y_revoca_refresh(cliente, monkeypatch):
    enviados = []

    async def enviar_falso(destino, token):
        enviados.append((destino, token))

    monkeypatch.setattr(correo, "enviar_recuperacion", enviar_falso)
    auth = await registrar_conductor(cliente, email="maria@example.com")

    for cuerpo in ({"identificacion": "1104567890"}, {"identificacion": "1100000000"}):
        respuesta = await cliente.post("/v1/auth/recuperacion", json=cuerpo)
        assert respuesta.status_code == 202  # siempre 202, exista o no
    assert len(enviados) == 1 and enviados[0][0] == "maria@example.com"
    token = enviados[0][1]

    cliente.reloj.avanzar(seconds=2)
    confirmar = await cliente.post(
        "/v1/auth/recuperacion/confirmar",
        json={"token": token, "contrasena_nueva": "NuevaClave2026"},
    )
    assert confirmar.status_code == 204

    repetido = await cliente.post(
        "/v1/auth/recuperacion/confirmar",
        json={"token": token, "contrasena_nueva": "OtraClave2026"},
    )
    assert repetido.status_code == 422
    assert repetido.json()["error"]["codigo"] == "TOKEN_RECUPERACION_INVALIDO"

    viejo = await cliente.post(
        "/v1/auth/refresh", json={"refresh_token": auth["refresh_token"]}
    )
    assert viejo.status_code == 401
    login = await cliente.post(
        "/v1/auth/login",
        json={"identificacion": "1104567890", "contrasena": "NuevaClave2026"},
    )
    assert login.status_code == 200


async def test_token_de_recuperacion_vence_a_los_30_minutos(cliente, monkeypatch):
    enviados = []

    async def enviar_falso(destino, token):
        enviados.append(token)

    monkeypatch.setattr(correo, "enviar_recuperacion", enviar_falso)
    await registrar_conductor(cliente)
    await cliente.post(
        "/v1/auth/recuperacion", json={"email": "c1104567890@example.com"}
    )
    cliente.reloj.avanzar(minutes=31)
    respuesta = await cliente.post(
        "/v1/auth/recuperacion/confirmar",
        json={"token": enviados[0], "contrasena_nueva": "NuevaClave2026"},
    )
    assert respuesta.status_code == 422


async def test_limite_de_intentos_de_login(cliente):
    cuerpo = {"identificacion": "1104567890", "contrasena": "incorrecta"}
    codigos = [
        (await cliente.post("/v1/auth/login", json=cuerpo)).status_code
        for _ in range(11)
    ]
    assert codigos[:10] == [401] * 10
    assert codigos[10] == 429


async def test_token_de_servicio_solo_acredita(cliente):
    servicio = await crear_usuario_rol(cliente, "SERVICIO", "0999999999")
    respuesta = await cliente.get(
        "/v1/vehiculos", headers=cabecera(servicio["access_token"])
    )
    assert respuesta.status_code == 403
    assert respuesta.json()["error"]["codigo"] == "SIN_PERMISO"
