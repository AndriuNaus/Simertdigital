import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../datos/api/simert_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/estado_simert.dart';
import '../../modelos/parqueo.dart';
import '../../util/formato.dart';
import '../../widgets/insignia_estado.dart';
import '../../widgets/vista_asincrona.dart';

/// Pantalla 6 del PDF — Mi parqueo (`GET /parqueos/activo` y
/// `POST /parqueos/{id}/finalizar`).
///
/// La cuenta regresiva apunta a `vence_en` del servidor; el reloj local solo
/// anima los segundos. No existe "Extender tiempo" (AGENTS.md §2.1): la
/// sesión ya reserva el máximo de la zona.
class PantallaMiParqueo extends ConsumerStatefulWidget {
  const PantallaMiParqueo({super.key});

  @override
  ConsumerState<PantallaMiParqueo> createState() => _PantallaMiParqueoState();
}

class _PantallaMiParqueoState extends ConsumerState<PantallaMiParqueo> {
  Timer? _reloj;
  int _segundos = 0;

  /// Clave de finalización por sesión: un reintento no cobra dos veces.
  final Map<String, String> _clavesFinalizar = <String, String>{};
  bool _finalizando = false;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      // Sin sesión activa no hay nada que animar ni sincronizar.
      if (!mounted || ref.read(parqueoActivoProvider).value == null) {
        return;
      }
      setState(() => _segundos++);
      // Cada minuto se sincroniza estado_fiscal y minutos con el servidor.
      if (_segundos % 60 == 0) {
        ref.invalidate(parqueoActivoProvider);
      }
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _finalizar(SesionParqueo sesion) async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalizar parqueo'),
        content: const Text(
          'Se cobrarán los bloques iniciados y se te reembolsará el resto '
          'de la reserva.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Finalizar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) {
      return;
    }
    setState(() => _finalizando = true);
    try {
      final SesionParqueo resultado = await ref
          .read(apiProvider)
          .finalizarParqueo(
            sesion.id,
            claveIdempotencia: _clavesFinalizar.putIfAbsent(
              sesion.id,
              nuevaClaveIdempotencia,
            ),
          );
      ref
        ..invalidate(parqueoActivoProvider)
        ..invalidate(billeteraProvider);
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Parqueo finalizado'),
          content: Text(
            'Tiempo: ${formatoDuracion(Duration(minutes: resultado.minutosTranscurridos))}\n'
            'Cobrado: ${formatoMoneda(resultado.montoCobradoCentavos ?? 0)}\n'
            'Reembolsado: ${formatoMoneda(resultado.reembolsoCentavos ?? 0)}',
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Listo'),
            ),
          ],
        ),
      );
    } on ErrorApi catch (error) {
      if (mounted) {
        mostrarMensaje(context, mensajeDeError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _finalizando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<SesionParqueo?> parqueo = ref.watch(parqueoActivoProvider);
    return CuerpoPantalla(
      anchoMaximo: 560,
      alRefrescar: () async {
        ref.invalidate(parqueoActivoProvider);
        await esperarSinError(ref.read(parqueoActivoProvider.future));
      },
      children: <Widget>[
        VistaAsincrona<SesionParqueo?>(
          valor: parqueo,
          alReintentar: () => ref.invalidate(parqueoActivoProvider),
          datos: (sesion) => sesion == null
              ? const _SinParqueo()
              : _DetalleParqueo(
                  sesion: sesion,
                  finalizando: _finalizando,
                  alFinalizar: () => _finalizar(sesion),
                ),
        ),
      ],
    );
  }
}

class _SinParqueo extends ConsumerWidget {
  const _SinParqueo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 24),
        Icon(
          Icons.local_parking,
          size: 64,
          color: tema.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text(
          'No tienes un parqueo activo',
          textAlign: TextAlign.center,
          style: tema.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Inícialo desde la pestaña Inicio cuando estés en un tramo SIMERT.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Center(
          child: OutlinedButton(
            onPressed: () =>
                irAPestanaConductor(context, ref, PestanaConductor.inicio),
            child: const Text('Ir al inicio'),
          ),
        ),
      ],
    );
  }
}

class _DetalleParqueo extends StatelessWidget {
  const _DetalleParqueo({
    required this.sesion,
    required this.finalizando,
    required this.alFinalizar,
  });

  final SesionParqueo sesion;
  final bool finalizando;
  final VoidCallback alFinalizar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    // Solo para mostrar: el vencimiento viene del servidor.
    final Duration restante = sesion.venceEn.difference(DateTime.now().toUtc());
    final double avance = sesion.maximoMinutos == 0
        ? 0
        : (restante.inSeconds / (sesion.maximoMinutos * 60)).clamp(0.0, 1.0);
    final bool vencida = restante.isNegative;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Mi parqueo',
                style: tema.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            InsigniaEstado(estado: sesion.estadoFiscal),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: SizedBox.square(
            dimension: 220,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                CircularProgressIndicator(
                  value: avance,
                  strokeWidth: 14,
                  backgroundColor: esquema.surfaceContainerHighest,
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        vencida ? 'Tiempo agotado' : 'Tiempo restante',
                        style: tema.textTheme.labelLarge,
                      ),
                      Text(
                        formatoCuentaRegresiva(restante),
                        key: const Key('cuenta-regresiva'),
                        style: tema.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      Text('Vence a las ${formatoHora(sesion.venceEn)}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DatoDetalle(
                        etiqueta: 'Placa',
                        valor: sesion.placa,
                      ),
                    ),
                    Expanded(
                      child: DatoDetalle(
                        etiqueta: 'Zona',
                        valor: sesion.zonaCodigo,
                      ),
                    ),
                    Expanded(
                      child: DatoDetalle(
                        etiqueta: 'Inicio',
                        valor: formatoHora(sesion.inicioEn),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(sesion.tramoNombre),
                const SizedBox(height: 4),
                Text(
                  'Reservado ${formatoMoneda(sesion.montoReservadoCentavos)} · '
                  '${formatoMoneda(sesion.tarifaBloqueCentavos)} cada '
                  '${sesion.bloqueMinutos} min',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: esquema.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: esquema.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              sesion.estadoFiscal == EstadoSimert.enGracia
                  ? 'Estás en los 15 minutos de gracia. Finaliza ahora para '
                        'evitar una infracción.'
                  : 'Ya tienes reservado el tiempo máximo de la zona. Al '
                        'finalizar pagas solo lo usado y el resto vuelve a tu '
                        'saldo.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: esquema.onSecondaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const Key('boton-finalizar-parqueo'),
          onPressed: finalizando ? null : alFinalizar,
          icon: const Icon(Icons.stop_circle_outlined),
          label: const Text('Finalizar parqueo'),
        ),
      ],
    );
  }
}
