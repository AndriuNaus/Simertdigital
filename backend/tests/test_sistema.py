from httpx import ASGITransport, AsyncClient

from app.api.sistema import obtener_repositorio_sistema
from app.main import app


class RepositorioFalso:
    def __init__(self, disponible: bool) -> None:
        self._disponible = disponible

    async def base_datos_disponible(self) -> bool:
        if not self._disponible:
            raise ConnectionError("sin base")
        return True


async def _get(ruta: str, disponible: bool = True):
    app.dependency_overrides[obtener_repositorio_sistema] = lambda: RepositorioFalso(
        disponible
    )
    try:
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as cliente:
            return await cliente.get(ruta)
    finally:
        app.dependency_overrides.clear()


async def test_health_responde_ok_con_base_disponible():
    respuesta = await _get("/v1/health")
    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["estado"] == "ok"
    assert cuerpo["base_datos"] == "ok"
    assert cuerpo["ahora"].endswith("Z")
    assert set(cuerpo) == {"estado", "version", "ahora", "base_datos"}


async def test_health_degradado_si_la_base_no_responde():
    respuesta = await _get("/v1/health", disponible=False)
    assert respuesta.status_code == 200
    assert respuesta.json()["estado"] == "degradado"
    assert respuesta.json()["base_datos"] == "error"


async def test_ruta_inexistente_usa_el_sobre_de_error():
    respuesta = await _get("/v1/no-existe")
    assert respuesta.status_code == 404
    error = respuesta.json()["error"]
    assert error["codigo"] == "NO_ENCONTRADO"
    assert error["trace_id"]
