"""Altas administrativas que no tienen endpoint en el MVP (ADR-0012).

Crea usuarios CONTROLADOR, ADMIN o SERVICIO, carga turnos de controlador y
acredita saldo de prueba a una billetera (sin pasar por la conciliación de
correos, que llega en TS-17/TS-18). La contraseña se lee de la variable
CONTRASENA o se pide por consola.

    docker compose exec backend python -m app.scripts.administracion \\
        crear-usuario --rol CONTROLADOR --identificacion 1100000001 \\
        --nombres Ana --apellidos Toledo

    docker compose exec backend python -m app.scripts.administracion \\
        crear-turno --identificacion 1100000001 --zona A \\
        --inicio 2026-12-04T13:00:00Z --fin 2026-12-04T21:00:00Z

    docker compose exec backend python -m app.scripts.administracion \\
        recargar-saldo --identificacion 1100000002 --monto 5.00 \\
        --motivo "Saldo de pruebas"
"""

import argparse
import asyncio
import getpass
import os
import sys
from datetime import datetime
from decimal import Decimal, InvalidOperation

from sqlalchemy.exc import DBAPIError, IntegrityError

from app.core import reloj
from app.core.base_datos import en_transaccion, obtener_fabrica
from app.core.config import obtener_configuracion
from app.core.seguridad import hashear_contrasena
from app.repositories.auditoria import RepositorioAuditoria
from app.repositories.billetera import RepositorioBilletera
from app.repositories.fiscalizacion import RepositorioFiscalizacion
from app.repositories.usuarios import RepositorioUsuarios

ROLES = ("CONDUCTOR", "CONTROLADOR", "ADMIN", "SERVICIO")
TOPE_RECARGA_CENTAVOS = 50000  # Igual que `ordenes_recarga.monto_centavos`.


def _fecha(texto: str) -> datetime:
    valor = datetime.fromisoformat(texto.replace("Z", "+00:00"))
    if valor.tzinfo is None:
        raise argparse.ArgumentTypeError("La fecha debe incluir zona (Z o -05:00).")
    return valor


def _centavos(texto: str) -> int:
    try:
        valor = Decimal(texto.replace(",", "."))
    except InvalidOperation:
        raise argparse.ArgumentTypeError("El monto no es un número válido.") from None
    if valor.as_tuple().exponent < -2:
        raise argparse.ArgumentTypeError("El monto admite como máximo dos decimales.")
    centavos = int(valor * 100)
    if centavos <= 0:
        raise argparse.ArgumentTypeError("El monto debe ser mayor a cero.")
    if centavos > TOPE_RECARGA_CENTAVOS:
        raise argparse.ArgumentTypeError("El monto supera el tope de $500.00.")
    return centavos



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


async def recargar_saldo(args: argparse.Namespace) -> str:
    """Acredita saldo sin conciliación bancaria (solo pruebas, TS-14/TS-15).

    Usa el mismo camino que una acreditación real: movimiento `CREDITO`
    `AJUSTE` y actualización del saldo en una sola transacción con
    `FOR UPDATE`, más una fila en `auditoria`.
    """
    if obtener_configuracion().entorno == "produccion" and not args.permitir_produccion:
        raise SystemExit(
            "Negado en producción. Usa --permitir-produccion solo para una "
            "corrección contable justificada."
        )
    async with obtener_fabrica()() as sesion:
        usuario = await RepositorioUsuarios(sesion).por_identificacion(
            args.identificacion
        )
        if not usuario or usuario["rol"] != "CONDUCTOR":
            raise SystemExit("La identificación no corresponde a un CONDUCTOR.")
        repo = RepositorioBilletera(sesion)

        async def transaccion():
            billetera = await repo.por_usuario(usuario["id"], bloquear=True)
            if not billetera:
                raise SystemExit("El conductor no tiene billetera.")
            billetera = dict(billetera)
            ahora = reloj.ahora()
            movimiento = await repo.aplicar_movimiento(
                billetera,
                tipo="CREDITO",
                concepto="AJUSTE",
                monto_centavos=args.monto,
                referencia=(args.motivo or "SALDO DE PRUEBAS")[:64],
                ahora=ahora,
            )
            await RepositorioAuditoria(sesion).registrar(
                actor_id=None,
                accion="SALDO_MANUAL",
                entidad="billeteras",
                entidad_id=billetera["id"],
                datos={
                    "monto_centavos": args.monto,
                    "motivo": args.motivo,
                    "movimiento_id": movimiento["id"],
                },
            )
            return movimiento

        movimiento = await en_transaccion(sesion, transaccion)
    return (
        f"Saldo acreditado: ${movimiento['monto_centavos'] / 100:.2f} "
        f"(nuevo saldo ${movimiento['saldo_resultante_centavos'] / 100:.2f})"
    )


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

    saldo = sub.add_parser("recargar-saldo")
    saldo.add_argument("--identificacion", required=True)
    saldo.add_argument("--monto", type=_centavos, required=True)
    saldo.add_argument("--motivo", default="Saldo de pruebas")
    saldo.add_argument(
        "--permitir-produccion",
        action="store_true",
        help="Permite la acreditación manual con ENTORNO=produccion.",
    )
    saldo.set_defaults(funcion=recargar_saldo)

    args = parser.parse_args()
    try:
        print(asyncio.run(args.funcion(args)))
    except IntegrityError as error:
        sys.exit(f"No se pudo guardar (dato repetido o turno cruzado): {error.orig}")
    except DBAPIError as error:
        sys.exit(f"Error de base de datos: {error.orig}")


if __name__ == "__main__":
    main()
