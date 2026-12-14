import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../datos/api/simert_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/estado_simert.dart';
import '../../modelos/parqueo.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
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

  /// Sesiones ya avisadas "10 min antes de vencer".
  final Set<String> _avisadas = <String>{};
  bool _finalizando = false;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) => _tic());
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  void _tic() {
    if (!mounted) {
      return;
    }
    final SesionParqueo? sesion = ref.read(parqueoActivoProvider).value;
    // Sin sesión activa no hay nada que animar ni sincronizar.
    if (sesion == null) {
      return;
    }
    setState(() => _segundos++);
    // Cada minuto se sincroniza estado_fiscal y minutos con el servidor.
    if (_segundos % 60 == 0) {
      ref.invalidate(parqueoActivoProvider);
    }
    final Duration restante = sesion.venceEn.difference(
      DateTime.now().toUtc(),
    );
    if (ref.read(avisoVencimientoProvider) &&
        !_avisadas.contains(sesion.id) &&
        restante.inSeconds > 0 &&
        restante.inMinutes < 10) {
      _avisadas.add(sesion.id);
      _avisarVencimiento(sesion, restante);
    }
  }

  Future<void> _avisarVencimiento(
    SesionParqueo sesion,
    Duration restante,
  ) async {
    await vibrar(fuerte: true);
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.notifications_active_outlined,
          color: context.marca.rojo,
          size: 36,
        ),
        title: const Text('Tu parqueo está por vencer'),
        content: Text(
          '${sesion.placa} vence a las ${formatoHora(sesion.venceEn)} '
          '(en ${restante.inMinutes + 1} min). Después tienes 15 min de '
          'gracia; pasado ese tiempo el controlador puede registrar una '
          'novedad.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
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
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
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
          icon: Icon(
            Icons.check_circle,
            color: context.marca.verde,
            size: 40,
          ),
          title: const Text('Parqueo finalizado'),
          content: Text(
            'Tiempo: ${formatoDuracion(Duration(minutes: resultado.minutosTranscurridos))}\n'
            'Cobrado: ${formatoMoneda(resultado.montoCobradoCentavos ?? 0)}\n'
            'Reembolsado: ${formatoMoneda(resultado.reembolsoCentavos ?? 0)}',
          ),
          actions: <Widget>[
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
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
    final SesionParqueo? sesion = parqueo.value;
    return LienzoSimert(
      respetarInferior: false,
      alRefrescar: () async {
        ref.invalidate(parqueoActivoProvider);
        await esperarSinError(ref.read(parqueoActivoProvider.future));
      },
      cabecera: CabeceraSimert(
        titulo: 'Mi parqueo',
        acciones: <Widget>[
          if (sesion != null) _PildoraCabecera(estado: sesion.estadoFiscal),
        ],
      ),
      pie: sesion == null
          ? null
          : <Widget>[
              FilledButton.icon(
                key: const Key('boton-finalizar-parqueo'),
                onPressed: _finalizando ? null : () => _finalizar(sesion),
                icon: _finalizando
                    ? const CargandoBoton()
                    : const Icon(Icons.stop_circle_outlined),
                label: const Text('Finalizar parqueo'),
              ),
            ],
      children: <Widget>[
        VistaAsincrona<SesionParqueo?>(
          valor: parqueo,
          alReintentar: () => ref.invalidate(parqueoActivoProvider),
          datos: (activa) => activa == null
              ? const _SinParqueo()
              : _DetalleParqueo(sesion: activa),
        ),
      ],
    );
  }
}

/// Píldora blanca "● ACTIVO" de la cabecera.
class _PildoraCabecera extends StatelessWidget {
  const _PildoraCabecera({required this.estado});

  final EstadoSimert estado;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertEstadoColors colores = tema.extension<SimertEstadoColors>()!;
    final Color color = colores.solidoPara(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: context.marca.tarjeta,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            estado.textoVisible,
            style: tema.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SinParqueo extends ConsumerWidget {
  const _SinParqueo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 24),
        const Center(
          child: IconoCuadrado(
            icono: Icons.local_parking_rounded,
            tamano: 96,
            circular: true,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'No tienes un parqueo activo',
          textAlign: TextAlign.center,
          style: tema.textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Inícialo desde Inicio cuando estés en una calle con señalización '
          'SIMERT. Se reserva el máximo de la zona y pagas solo lo que uses.',
          textAlign: TextAlign.center,
          style: tema.textTheme.bodyMedium?.copyWith(color: marca.textoSuave),
        ),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () =>
              irAPestanaConductor(context, ref, PestanaConductor.inicio),
          child: const Text('Ir al inicio'),
        ),
      ],
    );
  }
}

class _DetalleParqueo extends ConsumerWidget {
  const _DetalleParqueo({required this.sesion});

  final SesionParqueo sesion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final SimertEstadoColors colores = tema.extension<SimertEstadoColors>()!;
    // Solo para mostrar: el vencimiento viene del servidor.
    final Duration restante = sesion.venceEn.difference(DateTime.now().toUtc());
    final double avance = sesion.maximoMinutos == 0
        ? 0
        : restante.inSeconds / (sesion.maximoMinutos * 60);
    final bool vencida = restante.isNegative;
    final bool aviso = ref.watch(avisoVencimientoProvider);
    final double ancho = MediaQuery.sizeOf(context).width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 4),
        Center(
          child: AnilloTiempo(
            avance: vencida ? 1 : avance,
            tamano: ancho < 360 ? 210 : 240,
            color: vencida ? colores.solidoPara(sesion.estadoFiscal) : null,
            child: FittedBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    vencida ? 'Tiempo agotado' : 'Tiempo restante',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: marca.textoSuave,
                    ),
                  ),
                  Text(
                    formatoCuentaRegresiva(restante),
                    key: const Key('cuenta-regresiva'),
                    style: tema.textTheme.displayMedium?.copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      text: 'Vence a las ',
                      children: <InlineSpan>[
                        TextSpan(
                          text: formatoHora(sesion.venceEn),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: marca.textoSuave,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        TarjetaSimert(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: DatoCaja(
                  etiqueta: 'Placa',
                  valor: sesion.placa,
                  sinFondo: true,
                ),
              ),
              Expanded(
                child: DatoCaja(
                  etiqueta: 'Zona',
                  valor: sesion.zonaCodigo,
                  sinFondo: true,
                ),
              ),
              Expanded(
                child: DatoCaja(
                  etiqueta: 'Inicio',
                  valor: formatoHora(sesion.inicioEn),
                  sinFondo: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${sesion.tramoNombre}\n'
          'Reservado ${formatoMoneda(sesion.montoReservadoCentavos)} · '
          '${formatoMoneda(sesion.tarifaBloqueCentavos)} cada '
          '${sesion.bloqueMinutos} min',
          style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
        ),
        const SizedBox(height: 12),
        if (sesion.estadoFiscal == EstadoSimert.enGracia ||
            sesion.estadoFiscal == EstadoSimert.vencido)
          AvisoSimert(
            icono: Icons.warning_amber_rounded,
            conBorde: true,
            child: Text(
              sesion.estadoFiscal == EstadoSimert.enGracia
                  ? 'Estás en los 15 minutos de gracia. Finaliza ahora para '
                        'evitar una novedad.'
                  : 'Tu tiempo venció. Finaliza el parqueo y retira el '
                        'vehículo para evitar sanciones.',
            ),
          )
        else
          Material(
            color: marca.aviso,
            borderRadius: BorderRadius.circular(16),
            child: CheckboxListTile(
              value: aviso,
              onChanged: (valor) => ref
                  .read(avisoVencimientoProvider.notifier)
                  .cambiar(valor ?? false),
              secondary: Icon(
                Icons.notifications_none,
                color: marca.sobreAviso,
              ),
              title: Text(
                'Avisarme 10 min antes de vencer',
                style: tema.textTheme.titleSmall?.copyWith(
                  color: marca.sobreAviso,
                  fontWeight: FontWeight.w700,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          'Ya tienes reservado el tiempo máximo de la zona. Al finalizar pagas '
          'solo lo usado y el resto vuelve a tu saldo.',
          style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
        ),
      ],
    );
  }
}
