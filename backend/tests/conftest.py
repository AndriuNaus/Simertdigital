"""Fixtures de pruebas.

Las pruebas de integración usan una base PostgreSQL + PostGIS real indicada en
`DATABASE_URL_PRUEBAS` (por ejemplo, la del `docker compose`). Sin esa variable
se omiten y solo corren las pruebas unitarias.
"""

import asyncio
import os
import uuid
from datetime import UTC, datetime, timedelta
from pathlib import Path

import asyncpg
import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.core import reloj
from app.core.base_datos import obtener_sesion
from app.core.limite import limitador
from app.core.seguridad import hashear_contrasena
from app.main import app

URL_PRUEBAS = os.environ.get("DATABASE_URL_PRUEBAS")
MIGRACIONES = Path(__file__).resolve().parents[2] / "database" / "migrations"
TABLAS_VARIABLES = (
    "verificaciones, turnos_controlador, recuperaciones_contrasena, auditoria, "
    "claves_idempotencia, infracciones, movimientos_billetera, sesiones_parqueo, "
    "comprobantes_bancarios, ordenes_recarga, billeteras, nfc_tags, vehiculos, "
    "usuarios"
)
CONTRASENA = "Loja2026*"
# Punto sobre el eje del Tramo 01 de la semilla y otro a ~80 m al oeste.
DENTRO = {"latitud": -3.9943, "longitud": -79.204318}
FUERA = {"latitud": -3.9943, "longitud": -79.2050}


def _url_asyncpg() -> str:
    return URL_PRUEBAS.replace("postgresql+asyncpg://", "postgresql://")


@pytest.fixture(scope="session")
def base_migrada():
    if not URL_PRUEBAS:
        pytest.skip("DATABASE_URL_PRUEBAS no está definida")

    async def migrar():
        conexion = await asyncpg.connect(_url_asyncpg())
        try:
            for archivo in sorted(MIGRACIONES.glob("*.sql")):
                await conexion.execute(archivo.read_text(encoding="utf-8"))
        finally:
            await conexion.close()

    asyncio.run(migrar())
    return URL_PRUEBAS


class RelojFalso:
    def __init__(self) -> None:
        # Un minuto adelante para quedar después de los `now()` de la base.
        self.actual = datetime.now(UTC).replace(microsecond=0) + timedelta(minutes=1)

    def __call__(self) -> datetime:
        return self.actual

    def avanzar(self, **delta) -> None:
        self.actual += timedelta(**delta)


@pytest.fixture
def reloj_falso(monkeypatch) -> RelojFalso:
    falso = RelojFalso()
    monkeypatch.setattr(reloj, "ahora", falso)
    return falso


@pytest.fixture
async def bd(base_migrada):
    motor = create_async_engine(base_migrada, poolclass=NullPool)
    async with motor.begin() as conexion:
        await conexion.exec_driver_sql(f"TRUNCATE {TABLAS_VARIABLES} CASCADE")
    fabrica = async_sessionmaker(motor, expire_on_commit=False)

    async def sesion_prueba():
        async with fabrica() as sesion:
            yield sesion

    app.dependency_overrides[obtener_sesion] = sesion_prueba
    limitador.reiniciar()
    yield motor
    app.dependency_overrides.clear()
    await motor.dispose()


@pytest.fixture
async def cliente(bd, reloj_falso, tmp_path, monkeypatch):
    from app.core.config import obtener_configuracion

    configuracion = obtener_configuracion()
    monkeypatch.setattr(configuracion, "ruta_evidencias", str(tmp_path))
    # Las pruebas adelantan el reloj horas; el vencimiento de 15 min del access
    # token se prueba aparte en test_auth.py.
    monkeypatch.setattr(configuracion, "access_minutos", 7 * 24 * 60)
    async with AsyncClient(
        transport=ASGITransport(app=app), base_url="http://test"
    ) as c:
        c.bd = bd
        c.reloj = reloj_falso
        yield c


# --- Ayudas -------------------------------------------------------------------
def cabecera(token: str, clave: str | None = None) -> dict:
    datos = {"Authorization": f"Bearer {token}"}
    if clave:
        datos["Idempotency-Key"] = clave
    return datos


def nueva_clave() -> str:
    return str(uuid.uuid4())


async def registrar_conductor(cliente, identificacion="1104567890", email=None):
    respuesta = await cliente.post(
        "/v1/auth/registro",
        json={
            "identificacion": identificacion,
            "nombres": "María",
            "apellidos": "Jaramillo",
            "email": email or f"c{identificacion}@example.com",
            "contrasena": CONTRASENA,
        },
    )
    assert respuesta.status_code == 201, respuesta.text
    return respuesta.json()


async def crear_usuario_rol(cliente, rol: str, identificacion: str) -> dict:
    """Crea un usuario de rol administrativo directo en la base y lo autentica."""
    async with cliente.bd.begin() as conexion:
        await conexion.exec_driver_sql(
            "INSERT INTO usuarios (identificacion, nombres, apellidos, contrasena_hash,"
            " rol) VALUES ($1, 'Usuario', $2, $3, $4::rol_usuario)",
            (identificacion, rol.title(), hashear_contrasena(CONTRASENA), rol),
        )
    respuesta = await cliente.post(
        "/v1/auth/login",
        json={"identificacion": identificacion, "contrasena": CONTRASENA},
    )
    assert respuesta.status_code == 200, respuesta.text
    return respuesta.json()


async def dar_saldo(cliente, usuario_id: str, centavos: int) -> None:
    async with cliente.bd.begin() as conexion:
        await conexion.exec_driver_sql(
            "WITH b AS (UPDATE billeteras SET saldo_centavos = saldo_centavos + $2"
            " WHERE usuario_id = $1 RETURNING id, saldo_centavos)"
            " INSERT INTO movimientos_billetera (billetera_id, tipo, concepto,"
            " monto_centavos, saldo_resultante_centavos, referencia)"
            " SELECT id, 'CREDITO', 'AJUSTE', $2, saldo_centavos, 'prueba' FROM b",
            (uuid.UUID(usuario_id), centavos),
        )


async def vehiculo_con_nfc(
    cliente, token, placa="PBX-1234", uid="04A2:7B9C:11:60:80", codigo="LJ-7F3K-92QD"
) -> dict:
    vehiculo = await cliente.post(
        "/v1/vehiculos",
        headers=cabecera(token),
        json={"placa": placa, "marca": "Toyota", "modelo": "Corolla", "anio": 2021},
    )
    assert vehiculo.status_code == 201, vehiculo.text
    vinculo = await cliente.post(
        f"/v1/vehiculos/{vehiculo.json()['id']}/nfc",
        headers=cabecera(token),
        json={"uid": uid, "codigo_impreso": codigo},
    )
    assert vinculo.status_code == 201, vinculo.text
    return vehiculo.json()


async def conductor_listo(cliente, saldo=500, **kw) -> tuple[str, dict, dict]:
    """Conductor con saldo y vehículo con sticker: (token, auth, vehículo)."""
    auth = await registrar_conductor(
        cliente, **{k: v for k, v in kw.items() if k in ("identificacion", "email")}
    )
    token = auth["access_token"]
    if saldo:
        await dar_saldo(cliente, auth["usuario"]["id"], saldo)
    vehiculo = await vehiculo_con_nfc(
        cliente,
        token,
        **{k: v for k, v in kw.items() if k in ("placa", "uid", "codigo")},
    )
    return token, auth, vehiculo


async def iniciar_parqueo(cliente, token, vehiculo_id, clave=None, punto=None):
    return await cliente.post(
        "/v1/parqueos",
        headers=cabecera(token, clave or nueva_clave()),
        json={"vehiculo_id": vehiculo_id, **(punto or DENTRO)},
    )
