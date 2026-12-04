"""Límite de peticiones en memoria para las rutas públicas de `/auth` (429).

Basta para un solo proceso de uvicorn (MVP). Con varias réplicas habría que
moverlo a un almacén compartido.
"""

import time
from collections import defaultdict, deque

from app.core.errores import ErrorDominio


class LimitadorPeticiones:
    def __init__(self) -> None:
        self._eventos: dict[str, deque[float]] = defaultdict(deque)

    def verificar(self, clave: str, maximo: int, ventana_s: int) -> None:
        instante = time.monotonic()
        eventos = self._eventos[clave]
        while eventos and instante - eventos[0] > ventana_s:
            eventos.popleft()
        if len(eventos) >= maximo:
            espera = int(ventana_s - (instante - eventos[0])) + 1
            raise ErrorDominio(
                429,
                "DEMASIADAS_SOLICITUDES",
                f"Superó el límite de intentos. Reintente en {espera} s.",
                {"reintentar_en_s": espera},
            )
        eventos.append(instante)

    def reiniciar(self) -> None:
        self._eventos.clear()


limitador = LimitadorPeticiones()
