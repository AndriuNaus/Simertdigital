"""Logs en JSON con `trace_id` (docs/ARQUITECTURA.md §5)."""

import json
import logging
from contextvars import ContextVar
from datetime import UTC, datetime

trace_id_actual: ContextVar[str | None] = ContextVar("trace_id", default=None)


class FormatoJson(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        datos = {
            "en": datetime.now(UTC).isoformat().replace("+00:00", "Z"),
            "nivel": record.levelname,
            "logger": record.name,
            "mensaje": record.getMessage(),
            "trace_id": trace_id_actual.get(),
        }
        if record.exc_info:
            datos["excepcion"] = self.formatException(record.exc_info)
        return json.dumps(datos, ensure_ascii=False)


def configurar_logs(nivel: str) -> None:
    manejador = logging.StreamHandler()
    manejador.setFormatter(FormatoJson())
    raiz = logging.getLogger()
    raiz.handlers = [manejador]
    raiz.setLevel(nivel)
