"""Altas administrativas que no tienen endpoint en el MVP (ADR-0012).

Crea usuarios CONTROLADOR, ADMIN o SERVICIO y carga turnos de controlador.
La contraseña se lee de la variable CONTRASENA o se pide por consola.

    docker compose exec backend python -m app.scripts.administracion \\
        crear-usuario --rol CONTROLADOR --identificacion 1100000001 \\
        --nombres Ana --apellidos Toledo

    docker compose exec backend python -m app.scripts.administracion \\
        crear-turno --identificacion 1100000001 --zona A \\
        --inicio 2026-12-04T13:00:00Z --fin 2026-12-04T21:00:00Z
"""

import argparse
import asyncio
import getpass
import os
import sys
from datetime import datetime

from sqlalchemy.exc import DBAPIError, IntegrityError

from app.core import reloj
from app.core.base_datos import en_transaccion, obtener_fabrica
from app.core.seguridad import hashear_contrasena
from app.repositories.fiscalizacion import RepositorioFiscalizacion
from app.repositories.usuarios import RepositorioUsuarios

ROLES = ("CONDUCTOR", "CONTROLADOR", "ADMIN", "SERVICIO")


def _fecha(texto: str) -> datetime:
    valor = datetime.fromisoformat(texto.replace("Z", "+00:00"))
    if valor.tzinfo is None:
        raise argparse.ArgumentTypeError("La fecha debe incluir zona (Z o -05:00).")
    return valor


async def crear_usuario(args: argparse.Namespace) -> str:
    contrasena = os.environ.get("CONTRASENA") or getpass.getpass("Contraseña: ")
    if len(contrasena) < 8:
        raise SystemExit("La contraseña debe tener al menos 8 caracteres.")
    async with obtener_fabrica()() as sesion:
        usuarios = RepositorioUsuarios(sesion)

        async def transaccion():
            ahora = reloj.ahora()
            fila = await usuarios.crear(
                identificacion=args.identificacion,
                nombres=args.nombres,
                apellidos=args.apellidos,
                email=args.email,
                contrasena_hash=hashear_contrasena(contrasena),
                rol=args.rol,
                ahora=ahora,
            )
            if args.rol == "CONDUCTOR":
                await usuarios.crear_billetera(fila["id"], ahora)
            return fila

        fila = await en_transaccion(sesion, transaccion)
    return f"Usuario {fila['rol']} creado: {fila['id']}"


async def crear_turno(args: argparse.Namespace) -> str:
    async with obtener_fabrica()() as sesion:
        usuario = await RepositorioUsuarios(sesion).por_identificacion(
            args.identificacion
        )
        if not usuario or usuario["rol"] != "CONTROLADOR":
            raise SystemExit("La identificación no corresponde a un CONTROLADOR.")
        repo = RepositorioFiscalizacion(sesion)

        async def transaccion():
            return await repo.crear_turno(
                usuario["id"], args.zona, args.inicio, args.fin
            )

        fila = await en_transaccion(sesion, transaccion)
    if not fila:
        raise SystemExit(f"La zona {args.zona} no existe.")
    return f"Turno creado: {fila['id']}"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="comando", required=True)

    usuario = sub.add_parser("crear-usuario")
    usuario.add_argument("--rol", choices=ROLES, required=True)
    usuario.add_argument("--identificacion", required=True)
    usuario.add_argument("--nombres", required=True)
    usuario.add_argument("--apellidos", required=True)
    usuario.add_argument("--email")
    usuario.set_defaults(funcion=crear_usuario)

    turno = sub.add_parser("crear-turno")
    turno.add_argument("--identificacion", required=True)
    turno.add_argument("--zona", choices=("A", "B"), required=True)
    turno.add_argument("--inicio", type=_fecha, required=True)
    turno.add_argument("--fin", type=_fecha, required=True)
    turno.set_defaults(funcion=crear_turno)

    args = parser.parse_args()
    try:
        print(asyncio.run(args.funcion(args)))
    except IntegrityError as error:
        sys.exit(f"No se pudo guardar (dato repetido o turno cruzado): {error.orig}")
    except DBAPIError as error:
        sys.exit(f"Error de base de datos: {error.orig}")


if __name__ == "__main__":
    main()
