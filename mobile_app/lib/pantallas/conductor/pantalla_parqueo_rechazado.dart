import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/catalogo.dart';
import '../../util/formato.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_iniciar_parqueo.dart';

/// Pantalla 7 del PDF — Fuera de zona y motivos de rechazo.
///
/// Se muestra cuando `POST /parqueos` responde `FUERA_DE_GEOCERCA`,
/// `GPS_IMPRECISO`, `SALDO_INSUFICIENTE`, `VEHICULO_SIN_NFC` o
/// `SESION_ACTIVA_EXISTENTE`. En todos los casos no se cobró nada.
class PantallaParqueoRechazado extends ConsumerWidget {
  const PantallaParqueoRechazado({
    super.key,
    required this.error,
    required this.vehiculoId,
  });

  final ErrorApi error;
  final String vehiculoId;

  static const Map<String, String> _motivos = <String, String>{
    'FUERA_DE_GEOCERCA': 'Fuera de zona',
    'GPS_IMPRECISO': 'GPS impreciso',
    'SALDO_INSUFICIENTE': 'Saldo insuficiente',
    'VEHICULO_SIN_NFC': 'Sticker no vinculado',
    'SESION_ACTIVA_EXISTENTE': 'Ya tiene parqueo activo',
  };

  String get _titulo => switch (error.codigo) {
    'FUERA_DE_GEOCERCA' => 'Estás fuera de la zona SIMERT',
    'GPS_IMPRECISO' => 'Tu GPS no es suficientemente preciso',
    'SALDO_INSUFICIENTE' => 'Saldo insuficiente',
    'VEHICULO_SIN_NFC' => 'Tu vehículo no tiene sticker activo',
    'SESION_ACTIVA_EXISTENTE' => 'Ya tienes un parqueo activo',
    _ => 'No se pudo iniciar el parqueo',
  };

  IconData get _icono => switch (error.codigo) {
    'FUERA_DE_GEOCERCA' => Icons.wrong_location_outlined,
    'GPS_IMPRECISO' => Icons.gps_not_fixed,
    'SALDO_INSUFICIENTE' => Icons.money_off_outlined,
    'VEHICULO_SIN_NFC' => Icons.nfc,
    _ => Icons.timer_outlined,
  };

  void _verZonas(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _ListaZonas(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final Object? distancia = error.detalle['distancia_m'];
    final Object? requerido = error.detalle['requerido_centavos'];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Cerrar',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: CuerpoPantalla(
          anchoMaximo: 560,
          children: <Widget>[
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundColor: esquema.errorContainer,
                foregroundColor: esquema.onErrorContainer,
                child: Icon(_icono, size: 40),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _titulo,
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.mensaje,
              key: const Key('mensaje-rechazo'),
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'No se realizó ningún cobro y tu saldo se conserva.',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            if (distancia is num || requerido is num) ...<Widget>[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: <Widget>[
                      if (distancia is num)
                        Expanded(
                          child: DatoDetalle(
                            etiqueta: 'Tramo más cercano',
                            valor: 'a ${distancia.round()} m (máx. 15 m)',
                          ),
                        ),
                      if (requerido is num)
                        Expanded(
                          child: DatoDetalle(
                            etiqueta: 'Se requiere',
                            valor: formatoMoneda(requerido.toInt()),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'OTROS MOTIVOS DE RECHAZO',
              style: tema.textTheme.labelMedium?.copyWith(
                color: esquema.onSurfaceVariant,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final MapEntry<String, String> motivo in _motivos.entries)
                  Chip(
                    label: Text(motivo.value),
                    backgroundColor: motivo.key == error.codigo
                        ? esquema.errorContainer
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 24),
            if (error.codigo == 'SALDO_INSUFICIENTE')
              FilledButton.icon(
                onPressed: () =>
                    irAPestanaConductor(context, ref, PestanaConductor.saldo),
                icon: const Icon(Icons.add_card),
                label: const Text('Recargar saldo'),
              )
            else if (error.codigo == 'SESION_ACTIVA_EXISTENTE')
              FilledButton.icon(
                onPressed: () {
                  ref.invalidate(parqueoActivoProvider);
                  irAPestanaConductor(context, ref, PestanaConductor.parqueo);
                },
                icon: const Icon(Icons.timer_outlined),
                label: const Text('Ver mi parqueo'),
              )
            else if (error.codigo == 'VEHICULO_SIN_NFC')
              FilledButton.icon(
                onPressed: () => irAPestanaConductor(
                  context,
                  ref,
                  PestanaConductor.vehiculos,
                ),
                icon: const Icon(Icons.directions_car_outlined),
                label: const Text('Ver mis vehículos'),
              )
            else
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PantallaIniciarParqueo(vehiculoId: vehiculoId),
                  ),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Volver a intentar'),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _verZonas(context),
              child: const Text('Ver zonas y tramos'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zonas y tramos regulados (`GET /zonas` y `GET /zonas/{codigo}/tramos`).
class _ListaZonas extends ConsumerWidget {
  const _ListaZonas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Zona>> zonas = ref.watch(zonasProvider);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      builder: (context, scroll) => VistaAsincrona<List<Zona>>(
        valor: zonas,
        alReintentar: () => ref.invalidate(zonasProvider),
        datos: (lista) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            for (final Zona zona in lista) _GrupoZona(zona: zona),
          ],
        ),
      ),
    );
  }
}

class _GrupoZona extends ConsumerWidget {
  const _GrupoZona({required this.zona});

  final Zona zona;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final AsyncValue<List<Tramo>> tramos = ref.watch(
      tramosProvider(zona.codigo),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Zona ${zona.codigo} · ${zona.nombre}',
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '${formatoMoneda(zona.tarifaHoraCentavos)}/hora · máximo '
          '${formatoDuracion(Duration(minutes: zona.maximoMinutos))}',
        ),
        VistaAsincrona<List<Tramo>>(
          valor: tramos,
          datos: (lista) => Column(
            children: <Widget>[
              for (final Tramo tramo in lista)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(tramo.nombre),
                  subtitle: Text('${tramo.capacidadCajones} cajones'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
