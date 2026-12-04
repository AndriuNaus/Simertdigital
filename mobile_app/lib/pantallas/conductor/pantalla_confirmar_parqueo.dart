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
import '../../util/formato.dart';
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
/// El PDF ofrece elegir 30 min / 1 h / 1 h 30 / 2 h a $0,20 por bloque.
/// El contrato no tiene duración en `SesionCrear`: se reserva el máximo de la
/// zona (A: 4 × 25 ¢ = $1.00 por 2 h; B: 3 × 25 ¢ = $0.75 por 3 h), al
/// finalizar se cobra lo usado y se reembolsa el resto. La hora de
/// vencimiento la fija el servidor.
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
    final ColorScheme esquema = tema.colorScheme;
    final AsyncValue<Billetera> billetera = ref.watch(billeteraProvider);
    final List<Zona> zonas = ref.watch(zonasProvider).value ?? const <Zona>[];
    final Zona? zona = widget.zonaTramo?.zona;
    final int? saldo = billetera.value?.saldoCentavos;
    final int? reserva = zona?.reservaMaximaCentavos;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar parqueo')),
      body: SafeArea(
        child: CuerpoPantalla(
          anchoMaximo: 560,
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: DatoDetalle(
                            etiqueta: 'Vehículo',
                            valor: widget.vehiculo.placa,
                          ),
                        ),
                        Expanded(
                          child: DatoDetalle(
                            etiqueta: 'Zona',
                            valor: zona == null
                                ? 'Se confirma al iniciar'
                                : '${zona.codigo} · ${zona.nombre}',
                          ),
                        ),
                      ],
                    ),
                    if (widget.zonaTramo != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        widget.zonaTramo!.tramo.nombre,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Tiempo reservado',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (zona != null)
                      Text(
                        'Reservas el máximo continuo de la Zona ${zona.codigo}: '
                        '${formatoDuracion(Duration(minutes: zona.maximoMinutos))}'
                        ' (${formatoMoneda(zona.tarifaBloqueCentavos)} cada '
                        '${zona.bloqueMinutos} min). Al finalizar pagas solo '
                        'los bloques usados y se te reembolsa el resto.',
                      )
                    else ...<Widget>[
                      const Text(
                        'Se reserva el máximo continuo de la zona y al '
                        'finalizar pagas solo los bloques usados:',
                      ),
                      const SizedBox(height: 8),
                      for (final Zona z in zonas)
                        Text(
                          '• Zona ${z.codigo}: '
                          '${formatoMoneda(z.reservaMaximaCentavos)} por '
                          '${formatoDuracion(Duration(minutes: z.maximoMinutos))}',
                        ),
                    ],
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),
                    _FilaMonto(
                      etiqueta: 'Saldo actual',
                      valor: saldo == null ? '…' : formatoMoneda(saldo),
                    ),
                    if (reserva != null) ...<Widget>[
                      const SizedBox(height: 8),
                      _FilaMonto(
                        etiqueta: 'Reserva a debitar',
                        valor: formatoMoneda(reserva),
                        destacado: true,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'La hora de vencimiento la calcula el reloj del '
                      'servidor municipal.',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: esquema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('boton-confirmar-parqueo'),
              onPressed: _enviando ? null : _confirmar,
              icon: _enviando
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(
                reserva == null
                    ? 'Confirmar e iniciar'
                    : 'Confirmar y reservar ${formatoMoneda(reserva)}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaMonto extends StatelessWidget {
  const _FilaMonto({
    required this.etiqueta,
    required this.valor,
    this.destacado = false,
  });

  final String etiqueta;
  final String valor;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final TextStyle? estilo = destacado
        ? tema.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: tema.colorScheme.primary,
          )
        : tema.textTheme.bodyLarge;
    return Row(
      children: <Widget>[
        Expanded(child: Text(etiqueta, style: estilo)),
        Text(valor, style: estilo),
      ],
    );
  }
}
