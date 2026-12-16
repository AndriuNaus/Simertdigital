"""Casos de uso del tag `Parqueo` (RF-02, RF-05, ADR-0003, ADR-0008)."""

from datetime import datetime, timedelta
from typing import Any

from sqlalchemy.ext.asyncio import AsyncSession

from app.core import reloj
from app.core.errores import ErrorDominio, no_encontrado
from app.domain import fiscal
from app.domain.tarifas import liquidar, monto_reserva
from app.repositories.auditoria import RepositorioAuditoria
from app.repositories.billetera import RepositorioBilletera
from app.repositories.parqueo import RepositorioParqueo
from app.repositories.vehiculos import RepositorioVehiculos
from app.schemas.parqueo import SesionCrear, SesionParqueo, SesionVigente
from app.services.comun import a_sesion, con_idempotencia

MARGEN_GEOCERCA_M = 15
PRECISION_MAXIMA_M = 15


def _sesion_no_existe(sesion_id: Any) -> ErrorDominio:
    return no_encontrado("No se encontró la sesión.", {"sesion_id": str(sesion_id)})


async def iniciar(
    sesion: AsyncSession, usuario, clave: Any, datos: SesionCrear
) -> tuple[int, dict]:
    parqueo = RepositorioParqueo(sesion)
    vehiculos = RepositorioVehiculos(sesion)
    billeteras = RepositorioBilletera(sesion)

    async def operacion(ahora: datetime) -> tuple[int, dict]:
        if datos.precision_m is not None and datos.precision_m > PRECISION_MAXIMA_M:
            precision = round(datos.precision_m)
            raise ErrorDominio(
                422,
                "GPS_IMPRECISO",
                f"La precisión del GPS es de {precision} m (máximo "
                f"{PRECISION_MAXIMA_M} m). Espera unos segundos e intenta de nuevo.",
                {"precision_m": precision, "maximo_m": PRECISION_MAXIMA_M},
            )
        vehiculo = await vehiculos.bloquear(datos.vehiculo_id)
        if not vehiculo or vehiculo["usuario_id"] != usuario["id"]:
            raise no_encontrado(
                "No se encontró el vehículo.", {"vehiculo_id": str(datos.vehiculo_id)}
            )
        if not await vehiculos.nfc_activo_del_vehiculo(datos.vehiculo_id):
            raise ErrorDominio(
                422,
                "VEHICULO_SIN_NFC",
                f"El vehículo {vehiculo['placa']} no tiene un sticker NFC activo.",
                {"vehiculo_id": str(datos.vehiculo_id)},
            )
        tramo = await parqueo.tramo_mas_cercano(datos.latitud, datos.longitud)
        if not tramo or tramo["distancia_m"] > MARGEN_GEOCERCA_M:
            distancia = round(tramo["distancia_m"]) if tramo else None
            raise ErrorDominio(
                422,
                "FUERA_DE_GEOCERCA",
                (
                    f"El vehículo está a {distancia} m del tramo más cercano "
                    f"(máximo {MARGEN_GEOCERCA_M} m)."
                    if tramo
                    else "No hay tramos regulados registrados."
                ),
                {"distancia_m": distancia},
            )
        activa = await parqueo.activa_del_vehiculo(datos.vehiculo_id)
        if activa:
            raise ErrorDominio(
                409,
                "SESION_ACTIVA_EXISTENTE",
                f"El vehículo {vehiculo['placa']} ya tiene una sesión activa.",
                {"sesion_id": str(activa["id"])},
            )
        # Reglamento SIMERT: con salvoconducto (Art. 8) o vehículo eléctrico
        # (Disp. Gral. Quinta) no se cobra; con discapacidad el máximo es 2 h.
        hoy = ahora.astimezone(fiscal.ZONA_LOCAL).date()
        exoneracion = fiscal.exoneracion_vigente(
            vehiculo["exoneracion"], vehiculo["exoneracion_vigente_hasta"], hoy
        )
        maximo = fiscal.maximo_con_exoneracion(tramo["maximo_minutos"], exoneracion)
        reserva = (
            0
            if exoneracion != "NINGUNA"
            else monto_reserva(
                tramo["tarifa_hora_centavos"], tramo["bloque_minutos"], maximo
            )
        )
        billetera = await billeteras.por_usuario(usuario["id"], bloquear=True)
        saldo = billetera["saldo_centavos"] if billetera else 0
        if saldo < reserva:
            raise ErrorDominio(
                422,
                "SALDO_INSUFICIENTE",
                f"Se requieren {reserva} centavos y el saldo es {saldo}.",
                {"requerido_centavos": reserva, "saldo_centavos": saldo},
            )
        sesion_id = await parqueo.crear(
            {
                "vehiculo_id": datos.vehiculo_id,
                "tramo_id": tramo["id"],
                "inicio_en": ahora,
                "vence_en": ahora + timedelta(minutes=maximo),
                "tarifa_hora_centavos": tramo["tarifa_hora_centavos"],
                "tarifa_bloque_centavos": tramo["tarifa_bloque_centavos"],
                "bloque_minutos": tramo["bloque_minutos"],
                "maximo_minutos": maximo,
                "monto_reservado_centavos": reserva,
                "exoneracion": exoneracion,
                "latitud": round(datos.latitud, 6),
                "longitud": round(datos.longitud, 6),
                "idempotency_key": clave,
            }
        )
        if reserva > 0:
            await billeteras.aplicar_movimiento(
                dict(billetera),
                tipo="DEBITO",
                concepto="PARQUEO",
                monto_centavos=reserva,
                referencia=str(sesion_id),
                sesion_id=sesion_id,
                ahora=ahora,
            )
        await RepositorioAuditoria(sesion).registrar(
            actor_id=usuario["id"],
            accion="SESION_INICIADA",
            entidad="sesiones_parqueo",
            entidad_id=sesion_id,
            datos={
                "tramo_id": tramo["id"],
                "reserva_centavos": reserva,
                "exoneracion": exoneracion,
            },
        )
        fila = await parqueo.obtener(sesion_id)
        return 201, a_sesion(fila, ahora).model_dump(mode="json")

    return await con_idempotencia(
        sesion,
        endpoint="POST /parqueos",
        clave=clave,
        cuerpo={"usuario": str(usuario["id"]), **datos.model_dump(mode="json")},
        operacion=operacion,
    )


async def finalizar(
    sesion: AsyncSession, usuario, sesion_id: Any, clave: Any, cuerpo: dict
) -> tuple[int, dict]:
    parqueo = RepositorioParqueo(sesion)
    billeteras = RepositorioBilletera(sesion)

    async def operacion(ahora: datetime) -> tuple[int, dict]:
        fila = await parqueo.obtener(sesion_id, bloquear=True)
        if not fila or fila["usuario_id"] != usuario["id"]:
            raise _sesion_no_existe(sesion_id)
        if fila["estado"] != "ACTIVA":
            # Ya liquidada: se devuelve el mismo resultado (idempotente).
            return 200, a_sesion(fila, ahora).model_dump(mode="json")
        liquidacion = liquidar(
            fila["inicio_en"],
            ahora,
            tarifa_hora_centavos=fila["tarifa_hora_centavos"],
            bloque_minutos=fila["bloque_minutos"],
            maximo_minutos=fila["maximo_minutos"],
            reservado_centavos=fila["monto_reservado_centavos"],
        )
        if liquidacion.reembolso_centavos > 0:
            billetera = await billeteras.por_usuario(usuario["id"], bloquear=True)
            await billeteras.aplicar_movimiento(
                dict(billetera),
                tipo="CREDITO",
                concepto="REEMBOLSO",
                monto_centavos=liquidacion.reembolso_centavos,
                referencia=str(sesion_id),
                sesion_id=sesion_id,
                ahora=ahora,
            )
        await parqueo.finalizar(
            sesion_id,
            ahora,
            liquidacion.cobrado_centavos,
            liquidacion.reembolso_centavos,
        )
        await RepositorioAuditoria(sesion).registrar(
            actor_id=usuario["id"],
            accion="SESION_FINALIZADA",
            entidad="sesiones_parqueo",
            entidad_id=sesion_id,
            datos={
                "bloques": liquidacion.bloques,
                "cobrado_centavos": liquidacion.cobrado_centavos,
                "reembolso_centavos": liquidacion.reembolso_centavos,
            },
        )
        fila = await parqueo.obtener(sesion_id)
        return 200, a_sesion(fila, ahora).model_dump(mode="json")

    return await con_idempotencia(
        sesion,
        endpoint="POST /parqueos/{sesion_id}/finalizar",
        clave=clave,
        cuerpo={"usuario": str(usuario["id"]), "sesion_id": str(sesion_id), **cuerpo},
        operacion=operacion,
    )


async def vigente(sesion: AsyncSession, usuario, vehiculo_id: Any) -> SesionVigente:
    fila = await RepositorioParqueo(sesion).activa_del_usuario(
        usuario["id"], vehiculo_id
    )
    return SesionVigente(sesion=a_sesion(fila, reloj.ahora()) if fila else None)


async def detalle(sesion: AsyncSession, usuario, sesion_id: Any) -> SesionParqueo:
    fila = await RepositorioParqueo(sesion).obtener(sesion_id)
    if not fila or fila["usuario_id"] != usuario["id"]:
        raise _sesion_no_existe(sesion_id)
    return a_sesion(fila, reloj.ahora())
