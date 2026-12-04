"""Casos de uso del tag `Catálogo` (zonas y tramos)."""

import json

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errores import no_encontrado
from app.repositories.catalogo import RepositorioCatalogo
from app.schemas.catalogo import ListaTramos, ListaZonas, Tramo, Zona


def _json(valor):
    return json.loads(valor) if isinstance(valor, str) else valor


async def zonas(sesion: AsyncSession) -> ListaZonas:
    filas = await RepositorioCatalogo(sesion).zonas()
    return ListaZonas(items=[Zona(**dict(f)) for f in filas])


async def tramos(sesion: AsyncSession, zona_codigo: str) -> ListaTramos:
    repo = RepositorioCatalogo(sesion)
    codigo = zona_codigo.upper()
    if not await repo.existe_zona(codigo):
        raise no_encontrado("La zona no existe.", {"zona_codigo": zona_codigo})
    filas = await repo.tramos_de_zona(codigo)
    items = []
    for f in filas:
        datos = dict(f)
        datos["geom"] = _json(datos["geom"])
        datos["geocerca"] = _json(datos["geocerca"])
        datos["longitud_m"] = (
            float(datos["longitud_m"]) if datos["longitud_m"] else None
        )
        items.append(Tramo(**datos))
    return ListaTramos(items=items)
