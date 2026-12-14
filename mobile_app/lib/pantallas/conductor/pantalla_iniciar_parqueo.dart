import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/demo/servicios_demo.dart';
import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../modelos/catalogo.dart';
import '../../modelos/vehiculo.dart';
import '../../servicios/ubicacion.dart';
import '../../tema/tema_app.dart';
import '../../widgets/simert_ui.dart';
import 'pantalla_confirmar_parqueo.dart';

/// Precisión máxima aceptada, igual al margen de la geocerca (contrato,
/// `POST /parqueos` regla 5 → `422 GPS_IMPRECISO`).
const double precisionMaximaM = 15;

/// Pantalla 4 del PDF — Iniciar parqueo.
///
/// El PDF pide acercar el teléfono al parabrisas; AGENTS.md §2.1 lo prohíbe
/// ("el conductor NO vuelve a escanear el NFC"). Se conserva el diseño
/// (fondo rojo y pulso amarillo) pero lo que se verifica es el vehículo
/// vinculado y la posición GPS con su precisión.
class PantallaIniciarParqueo extends ConsumerStatefulWidget {
  const PantallaIniciarParqueo({super.key, required this.vehiculoId});

  final String vehiculoId;

  @override
  ConsumerState<PantallaIniciarParqueo> createState() =>
      _PantallaIniciarParqueoState();
}

class _PantallaIniciarParqueoState
    extends ConsumerState<PantallaIniciarParqueo> {
  PosicionGps? _posicion;
  String? _errorUbicacion;
  bool _buscando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ubicar());
  }

  Future<void> _ubicar() async {
    setState(() {
      _buscando = true;
      _errorUbicacion = null;
    });
    try {
      final PosicionGps posicion = await ref
          .read(ubicacionProvider)
          .posicionActual();
      if (mounted) {
        setState(() => _posicion = posicion);
      }
    } on ErrorUbicacion catch (error) {
      if (mounted) {
        setState(() => _errorUbicacion = error.mensaje);
      }
    } on Object {
      if (mounted) {
        setState(() => _errorUbicacion = 'No se pudo obtener la ubicación.');
      }
    } finally {
      if (mounted) {
        setState(() => _buscando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final List<Vehiculo> vehiculos =
        ref.watch(vehiculosProvider).value ?? const <Vehiculo>[];
    final Vehiculo? vehiculo = vehiculos
        .where((v) => v.id == widget.vehiculoId)
        .firstOrNull;
    final PosicionGps? posicion = _posicion;
    final bool precisa =
        posicion != null && posicion.precisionM <= precisionMaximaM;
    final AsyncValue<({Zona zona, Tramo tramo})?>? tramo = posicion == null
        ? null
        : ref.watch(
            tramoLocalProvider((
              latitud: posicion.latitud,
              longitud: posicion.longitud,
            )),
          );
    final bool listo =
        vehiculo != null &&
        vehiculo.tieneStickerActivo &&
        precisa &&
        !_buscando;
    final ServicioUbicacion servicio = ref.watch(ubicacionProvider);

    final String titulo = _buscando
        ? 'Verificando tu ubicación'
        : _errorUbicacion != null
        ? 'Sin ubicación'
        : listo
        ? 'Todo listo para parquear'
        : 'Revisa tu ubicación';

    return Scaffold(
      backgroundColor: marca.cabeceraOscura,
      body: LienzoSimert(
        cabecera: CabeceraSimert(
          titulo: AppLocalizations.of(context).iniciarParqueo,
          alVolver: () => Navigator.of(context).maybePop(),
          iconoVolver: Icons.close,
          color: marca.cabeceraOscura,
          conFranja: false,
        ),
        pie: <Widget>[
          FilledButton.icon(
            key: const Key('boton-continuar-parqueo'),
            style: EstilosBoton.amarillo(context),
            onPressed: listo
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PantallaConfirmarParqueo(
                        vehiculo: vehiculo!,
                        posicion: posicion!,
                        zonaTramo: tramo?.value,
                      ),
                    ),
                  )
                : null,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Continuar'),
          ),
          Center(
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: marca.sobreCabecera,
              ),
              onPressed: _buscando ? null : _ubicar,
              child: const Text('¿Se movió tu auto? Volver a ubicar'),
            ),
          ),
        ],
        children: <Widget>[
          Center(
            child: PulsoSimert(
              icono: Icons.my_location,
              tamano: 210,
              animar: _buscando,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall?.copyWith(
              color: marca.sobreCabecera,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tu vehículo ya está vinculado: no necesitas acercar el teléfono '
            'al sticker. Solo validamos que estés en un tramo SIMERT.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: marca.sobreCabeceraSuave,
            ),
          ),
          const SizedBox(height: 20),
          TarjetaSimert(
            relleno: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: <Widget>[
                FilaPaso(
                  estado: vehiculo != null && vehiculo.tieneStickerActivo
                      ? EstadoPaso.ok
                      : EstadoPaso.error,
                  titulo: vehiculo == null
                      ? 'Vehículo no encontrado'
                      : 'Vehículo ${vehiculo.placa}',
                  detalle: vehiculo == null
                      ? 'Vuelve al inicio y elige un vehículo.'
                      : vehiculo.tieneStickerActivo
                      ? 'Sticker ${vehiculo.nfc!.codigoImpreso} activo'
                      : 'Sin sticker NFC activo',
                ),
                const Divider(),
                FilaPaso(
                  estado: _buscando
                      ? EstadoPaso.cargando
                      : _errorUbicacion != null
                      ? EstadoPaso.error
                      : precisa
                      ? EstadoPaso.ok
                      : EstadoPaso.alerta,
                  titulo: _buscando
                      ? 'Obteniendo ubicación…'
                      : _errorUbicacion != null
                      ? 'Ubicación no disponible'
                      : precisa
                      ? 'Ubicación lista'
                      : 'GPS impreciso',
                  detalle:
                      _errorUbicacion ??
                      (posicion == null
                          ? 'Usamos el GPS del teléfono.'
                          : 'Precisión ± ${posicion.precisionM.round()} m '
                                '(máximo ${precisionMaximaM.round()} m)'),
                ),
                if (tramo != null) ...<Widget>[
                  const Divider(),
                  FilaPaso(
                    estado: switch (tramo) {
                      AsyncData(:final value) =>
                        value == null ? EstadoPaso.alerta : EstadoPaso.ok,
                      AsyncError() => EstadoPaso.alerta,
                      _ => EstadoPaso.cargando,
                    },
                    titulo: switch (tramo) {
                      AsyncData(:final value) =>
                        value == null
                            ? 'No pareces estar en un tramo SIMERT'
                            : 'Zona ${value.zona.codigo} · ${value.zona.nombre}',
                      AsyncError() => 'No se pudo cargar el mapa de zonas',
                      _ => 'Buscando tramo…',
                    },
                    detalle: switch (tramo) {
                      AsyncData(:final value) =>
                        value?.tramo.nombre ??
                            'El servidor confirmará al iniciar.',
                      _ => 'El servidor confirmará al iniciar.',
                    },
                  ),
                ],
              ],
            ),
          ),
          if (servicio is UbicacionDemo) ...<Widget>[
            const SizedBox(height: 16),
            _SimuladorUbicacion(
              servicio: servicio,
              alCambiar: _buscando ? null : _ubicar,
            ),
          ],
        ],
      ),
    );
  }
}

/// Solo en modo demo: elige dónde "está" el teléfono para probar los
/// rechazos de la pantalla 7.
class _SimuladorUbicacion extends StatelessWidget {
  const _SimuladorUbicacion({required this.servicio, required this.alCambiar});

  final UbicacionDemo servicio;
  final VoidCallback? alCambiar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return ValueListenableBuilder<EscenarioUbicacion>(
      valueListenable: servicio.escenario,
      builder: (context, actual, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'MODO DEMO · SIMULAR UBICACIÓN',
            textAlign: TextAlign.center,
            style: tema.textTheme.labelSmall?.copyWith(
              color: marca.sobreCabeceraSuave,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final EscenarioUbicacion e in EscenarioUbicacion.values)
                ChoiceChip(
                  label: Text(e.etiqueta),
                  selected: e == actual,
                  onSelected: alCambiar == null
                      ? null
                      : (_) {
                          servicio.escenario.value = e;
                          alCambiar!();
                        },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
