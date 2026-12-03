"""Worker de conciliación de pagos (esqueleto de TS-05).

Hoy solo comprueba en cada ciclo que la API responde en `GET /v1/health`.
La lectura IMAP/Gmail API, el extractor (TS-17) y la llamada a
`POST /billetera/acreditaciones` (TS-18) se agregan en sus tareas.

Ejecutar: `python -m worker_pagos.main`
"""

import json
import logging
import os
import signal
import threading
from datetime import UTC, datetime

import httpx

API_URL = os.environ.get("API_URL", "http://localhost:8000/v1")
INTERVALO_SEGUNDOS = int(os.environ.get("INTERVALO_SEGUNDOS", "300"))

logger = logging.getLogger("worker_pagos")
detener = threading.Event()


class FormatoJson(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        return json.dumps(
            {
                "en": datetime.now(UTC).isoformat().replace("+00:00", "Z"),
                "nivel": record.levelname,
                "logger": record.name,
                "mensaje": record.getMessage(),
            },
            ensure_ascii=False,
        )


def ejecutar_ciclo(cliente: httpx.Client) -> None:
    try:
        salud = cliente.get(f"{API_URL}/health").json()
        logger.info("API %s, base de datos %s", salud["estado"], salud["base_datos"])
    except (httpx.HTTPError, ValueError, KeyError):
        logger.warning("La API no responde en %s", API_URL)
    logger.info("Lectura de correos pendiente de TS-17/TS-18")


def main() -> None:
    manejador = logging.StreamHandler()
    manejador.setFormatter(FormatoJson())
    logging.basicConfig(level=os.environ.get("NIVEL_LOG", "INFO"), handlers=[manejador])
    signal.signal(signal.SIGTERM, lambda *_: detener.set())

    logger.info("Worker iniciado; ciclo cada %s s", INTERVALO_SEGUNDOS)
    with httpx.Client(timeout=10) as cliente:
        while not detener.is_set():
            ejecutar_ciclo(cliente)
            detener.wait(INTERVALO_SEGUNDOS)
    logger.info("Worker detenido")


if __name__ == "__main__":
    main()
