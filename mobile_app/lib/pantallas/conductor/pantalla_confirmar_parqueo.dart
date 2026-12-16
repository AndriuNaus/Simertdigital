import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../datos/api/simert_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/billetera.dart';
import '../../modelos/catalogo.dart';
import '../../modelos/parqueo.dart';
import '../../modelos/vehiculo.dart';
import '../../servicios/ubicacion.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_parqueo_rechazado.dart';

/// Códigos del contrato que llevan a la pantalla "Fuera de zona / rechazo".
const Set<String> codigosRechazoParqueo = <String>{
  'FUERA_DE_GEOCERCA',
  'GPS_IMPRECISO',
  'SALDO_INSUFICIENTE',
  'VEHICULO_SIN_NFC',
  'SESION_ACTIVA_EXISTENTE',
};

/// Pantalla 5 del PDF — Confirmar parqueo (`POST /parqueos`).
///
/// El PDF ofrece elegir 30 min / 1 h / 1 h 30 / 2 h. El contrato no tiene
/// duración en `SesionCrear`: se reserva el máximo de la zona (Res. 33-A-2025,
/// Art. 12: A 8 fracciones de 15 min = $1.00 por 2 h; B 6 de 30 min = $0.75
/// por 3 h), al finalizar se cobra lo usado y se reembolsa el resto. Con
/// salvoconducto de discapacidad o vehículo eléctrico no se reserva nada. La grilla del PDF se conserva como tabla
/// de tarifas, con el máximo marcado como reservado.
class PantallaConfirmarParqueo extends ConsumerStatefulWidget {
  const PantallaConfirmarParqueo({
    super.key,
    required this.vehiculo,
    required this.posicion,
    this.zonaTramo,
  });

  final Vehiculo vehiculo;
  final PosicionGps posicion;

  /// Indicación local del tramo; puede ser `null`.
  final ({Zona zona, Tramo tramo})? zonaTramo;

  @override
  ConsumerState<PantallaConfirmarParqueo> createState() =>
      _PantallaConfirmarParqueoState();
}

class _PantallaConfirmarParqueoState
    extends ConsumerState<PantallaConfirmarParqueo> {
  /// Una clave por intento lógico: los reintentos reutilizan la misma.
  final String _claveIdempotencia = nuevaClaveIdempotencia();
  bool _enviando = false;

  Future<void> _confirmar() async {
    setState(() => _enviando = true);
    try {
      await ref
          .read(apiProvider)
          .iniciarParqueo(
            SesionCrear(
              vehiculoId: widget.vehiculo.id,
              latitud: widget.posicion.latitud,
              longitud: widget.posicion.longitud,
              precisionM: widget.posicion.precisionM,
            ),
            claveIdempotencia: _claveIdempotencia,
          );
      ref
        ..invalidate(parqueoActivoProvider)
        ..invalidate(billeteraProvider);
      await vibrar();
      if (mounted) {
        irAPestanaConductor(context, ref, PestanaConductor.parqueo);
        mostrarMensaje(context, 'Parqueo iniciado. Tiempo reservado.');
      }
    } on ErrorApi catch (error) {
      if (!mounted) {
        return;
      }
      if (codigosRechazoParqueo.contains(error.codigo)) {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => PantallaParqueoRechazado(
              error: error,
              vehiculoId: widget.vehiculo.id,
            ),
          ),
        );
        return;
      }
      mostrarMensaje(context, mensajeDeError(error));
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AsyncValue<Billetera> billetera = ref.watch(billeteraProvider);
    final List<Zona> zonas = ref.watch(zonasProvider).value ?? const <Zona>[];
    final Zona? zona = widget.zonaTramo?.zona;
    final int? saldo = billetera.value?.saldoCentavos;
    final ExoneracionVehiculo? exoneracion =
        widget.vehiculo.exoneracion?.vigente ?? false
        ? widget.vehiculo.exoneracion
        : null;
    final int? reserva = exoneracion != null ? 0 : zona?.reservaMaximaCentavos;
    final bool alcanza = saldo == null || reserva == null || saldo >= reserva;
    // Indicativo: el vencimiento oficial lo fija el reloj del servidor.
    final DateTime? venceAprox = zona == null
        ? null
        : DateTime.now().toUtc().add(Duration(minutes: zona.maximoMinutos));

    return PantallaSimert(
      cabecera: CabeceraSimert(
        titulo: 'Confirmar parqueo',
        alVolver: () => Navigator.of(context).maybePop(),
      ),
      pie: <Widget>[
        FilledButton.icon(
          key: const Key('boton-confirmar-parqueo'),
          onPressed: _enviando ? null : _confirmar,
          icon: _enviando ? const CargandoBoton() : const Icon(Icons.check),
          label: Text(
            reserva == null || reserva == 0
                ? 'Confirmar e iniciar'
                : 'Confirmar y reservar ${formatoMoneda(reserva)}',
          ),
        ),
        Text(
          'El tiempo se calcula con el reloj del servidor municipal.',
          textAlign: TextAlign.center,
          style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
        ),
      ],
      children: <Widget>[
        TarjetaSimert(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.check, color: marca.verdeTexto),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ubicación verificada · '
                      '± ${widget.posicion.precisionM.round()} m',
                      style: tema.textTheme.titleSmall?.copyWith(
                        color: marca.verdeTexto,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: DatoCaja(
                      etiqueta: 'Vehículo',
                      valor: widget.vehiculo.placa,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DatoCaja(
                      etiqueta: 'Zona',
                      valor: zona == null
                          ? 'Al iniciar'
                          : '${zona.codigo} · ${zona.nombre}',
                    ),
                  ),
                ],
              ),
              if (widget.zonaTramo != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  widget.zonaTramo!.tramo.nombre,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: marca.textoSuave,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (exoneracion != null) ...<Widget>[
          const SizedBox(height: 12),
          AvisoSimert(
            key: const Key('aviso-exoneracion'),
            icono: exoneracion.esDiscapacidad
                ? Icons.accessible_rounded
                : Icons.electric_car_outlined,
            child: Text(
              exoneracion.esDiscapacidad
                  ? '${exoneracion.etiqueta}: el parqueo no tiene costo y dura '
                        'hasta 2 h (Res. 33-A-2025, Art. 8).'
                  : '${exoneracion.etiqueta}: el parqueo no tiene costo '
                        '(Disposición General Quinta).',
            ),
          ),
        ],
        const SizedBox(height: 20),
        TituloSeccion(
          titulo: zona == null ? 'Tarifas' : 'Tarifa de la Zona ${zona.codigo}',
        ),
        if (zona != null)
          _GrillaTarifa(zona: zona)
        else
          for (final Zona z in zonas)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '• Zona ${z.codigo}: reserva de '
                '${formatoMoneda(z.reservaMaximaCentavos)} por '
                '${formatoDuracionCorta(Duration(minutes: z.maximoMinutos))}',
              ),
            ),
        const SizedBox(height: 10),
        Text(
          'Se reserva el máximo continuo de la zona. Al finalizar pagas solo '
          'las fracciones usadas y el resto vuelve a tu saldo. Tienes '
          '${zona?.graciaMinutos ?? 15} min de gracia después del vencimiento.',
          style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
        ),
        const SizedBox(height: 16),
        TarjetaSimert(
          child: Column(
            children: <Widget>[
              if (venceAprox != null)
                FilaValor(
                  etiqueta: 'Vence a las (aprox.)',
                  valor: formatoHora(venceAprox),
                ),
              FilaValor(
                etiqueta: 'Saldo actual',
                valor: saldo == null ? '…' : formatoMoneda(saldo),
              ),
              if (reserva != null) ...<Widget>[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(),
                ),
                FilaValor(
                  etiqueta: 'Total a reservar',
                  valor: formatoMoneda(reserva),
                  destacado: true,
                ),
              ],
            ],
          ),
        ),
        if (!alcanza) ...<Widget>[
          const SizedBox(height: 12),
          AvisoSimert(
            icono: Icons.account_balance_wallet_outlined,
            conBorde: true,
            child: Text(
              'Tu saldo no alcanza para la reserva. Recarga al menos '
              '${formatoMoneda(reserva! - saldo!)} desde la pestaña Saldo.',
            ),
          ),
        ],
      ],
    );
  }
}

/// Bloques de la zona como en la grilla "¿Cuánto tiempo?" del PDF.
class _GrillaTarifa extends StatelessWidget {
  const _GrillaTarifa({required this.zona});

  final Zona zona;

  @override
  Widget build(BuildContext context) {
    final int bloques = zona.bloqueMinutos == 0
        ? 0
        : zona.maximoMinutos ~/ zona.bloqueMinutos;
    final List<Widget> celdas = <Widget>[
      for (int i = 1; i <= bloques; i++)
        _CeldaTarifa(
          minutos: i * zona.bloqueMinutos,
          centavos: zona.costoFracciones(i),
          maximo: i == bloques,
        ),
    ];
    return Column(
      children: <Widget>[
        for (int i = 0; i < celdas.length; i += 2) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: celdas[i]),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < celdas.length
                    ? celdas[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CeldaTarifa extends StatelessWidget {
  const _CeldaTarifa({
    required this.minutos,
    required this.centavos,
    required this.maximo,
  });

  final int minutos;
  final int centavos;
  final bool maximo;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Color texto = maximo
        ? (tema.brightness == Brightness.dark
              ? tema.colorScheme.primary
              : marca.rojo)
        : tema.colorScheme.onSurface;
    return TarjetaSimert(
      destacada: maximo,
      color: maximo ? marca.rosa : null,
      relleno: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: <Widget>[
          Text(
            formatoDuracionCorta(Duration(minutes: minutos)),
            textAlign: TextAlign.center,
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: texto,
            ),
          ),
          Text(
            maximo
                ? '${formatoMoneda(centavos)} · reservado'
                : formatoMoneda(centavos),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodySmall?.copyWith(
              color: maximo ? texto : marca.textoSuave,
              fontWeight: maximo ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
