import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../modelos/catalogo.dart';
import '../../modelos/vehiculo.dart';
import '../../servicios/ubicacion.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_confirmar_parqueo.dart';

/// Precisión máxima aceptada, igual al margen de la geocerca (contrato,
/// `POST /parqueos` regla 5 → `422 GPS_IMPRECISO`).
const double precisionMaximaM = 15;

/// Pantalla 4 del PDF — Iniciar parqueo.
///
/// El PDF pide acercar el teléfono al parabrisas; AGENTS.md §2.1 lo prohíbe
/// ("el conductor NO vuelve a escanear el NFC"). Aquí se verifica el
/// vehículo seleccionado y se toma la posición GPS con su precisión.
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
    final ColorScheme esquema = tema.colorScheme;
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

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).iniciarParqueo)),
      body: SafeArea(
        child: CuerpoPantalla(
          anchoMaximo: 560,
          children: <Widget>[
            Center(
              child: CircleAvatar(
                radius: 56,
                backgroundColor: esquema.primaryContainer,
                foregroundColor: esquema.onPrimaryContainer,
                child: const Icon(Icons.my_location, size: 48),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Verificando tu ubicación',
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'No necesitas acercar el teléfono al sticker: tu vehículo ya '
              'está vinculado. Solo validamos que estés en un tramo SIMERT.',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: <Widget>[
                  _Paso(
                    estado: vehiculo == null
                        ? _EstadoPaso.error
                        : vehiculo.tieneStickerActivo
                        ? _EstadoPaso.ok
                        : _EstadoPaso.error,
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
                  _Paso(
                    estado: _buscando
                        ? _EstadoPaso.cargando
                        : _errorUbicacion != null
                        ? _EstadoPaso.error
                        : precisa
                        ? _EstadoPaso.ok
                        : _EstadoPaso.alerta,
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
                    _Paso(
                      estado: switch (tramo) {
                        AsyncData(:final value) =>
                          value == null ? _EstadoPaso.alerta : _EstadoPaso.ok,
                        AsyncError() => _EstadoPaso.alerta,
                        _ => _EstadoPaso.cargando,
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
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('boton-continuar-parqueo'),
              onPressed:
                  vehiculo != null && vehiculo.tieneStickerActivo && precisa
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PantallaConfirmarParqueo(
                          vehiculo: vehiculo,
                          posicion: posicion,
                          zonaTramo: tramo?.value,
                        ),
                      ),
                    )
                  : null,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Continuar'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _buscando ? null : _ubicar,
              icon: const Icon(Icons.refresh),
              label: const Text('Volver a ubicar'),
            ),
          ],
        ),
      ),
    );
  }
}

enum _EstadoPaso { ok, alerta, error, cargando }

class _Paso extends StatelessWidget {
  const _Paso({
    required this.estado,
    required this.titulo,
    required this.detalle,
  });

  final _EstadoPaso estado;
  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    final ColorScheme esquema = Theme.of(context).colorScheme;
    return ListTile(
      leading: switch (estado) {
        _EstadoPaso.cargando => const SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        _EstadoPaso.ok => Icon(Icons.check_circle, color: esquema.primary),
        _EstadoPaso.alerta => Icon(
          Icons.warning_amber_rounded,
          color: esquema.tertiary,
        ),
        _EstadoPaso.error => Icon(Icons.cancel, color: esquema.error),
      },
      title: Text(titulo),
      subtitle: Text(detalle),
    );
  }
}
