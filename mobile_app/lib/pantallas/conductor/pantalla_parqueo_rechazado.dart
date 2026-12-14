import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/catalogo.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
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
    'SALDO_INSUFICIENTE' => Icons.account_balance_wallet_outlined,
    'VEHICULO_SIN_NFC' => Icons.contactless_outlined,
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
    final SimertMarca marca = context.marca;
    final Object? distancia = error.detalle['distancia_m'];
    final Object? requerido = error.detalle['requerido_centavos'];
    final bool fueraDeZona = error.codigo == 'FUERA_DE_GEOCERCA';

    final Widget accionPrincipal = switch (error.codigo) {
      'SALDO_INSUFICIENTE' => FilledButton.icon(
        onPressed: () =>
            irAPestanaConductor(context, ref, PestanaConductor.saldo),
        icon: const Icon(Icons.add_card),
        label: const Text('Recargar saldo'),
      ),
      'SESION_ACTIVA_EXISTENTE' => FilledButton.icon(
        onPressed: () {
          ref.invalidate(parqueoActivoProvider);
          irAPestanaConductor(context, ref, PestanaConductor.parqueo);
        },
        icon: const Icon(Icons.timer_outlined),
        label: const Text('Ver mi parqueo'),
      ),
      'VEHICULO_SIN_NFC' => FilledButton.icon(
        onPressed: () =>
            irAPestanaConductor(context, ref, PestanaConductor.vehiculos),
        icon: const Icon(Icons.directions_car_outlined),
        label: const Text('Ver mis vehículos'),
      ),
      _ => FilledButton(
        onPressed: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => PantallaIniciarParqueo(vehiculoId: vehiculoId),
          ),
        ),
        child: const Text('Volver a intentar'),
      ),
    };

    return Scaffold(
      body: LienzoSimert(
        cabecera: Padding(
          padding: EdgeInsets.fromLTRB(
            8,
            MediaQuery.paddingOf(context).top + 8,
            8,
            0,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Cerrar',
              icon: const Icon(Icons.close, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
        pie: <Widget>[
          accionPrincipal,
          Center(
            child: TextButton(
              onPressed: () => _verZonas(context),
              child: const Text('Ver mapa de zonas'),
            ),
          ),
        ],
        children: <Widget>[
          Center(
            child: IconoCuadrado(icono: _icono, tamano: 104, circular: true),
          ),
          const SizedBox(height: 18),
          Text(
            _titulo,
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall,
          ),
          const SizedBox(height: 10),
          Text(
            error.mensaje,
            key: const Key('mensaje-rechazo'),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyLarge?.copyWith(color: marca.textoSuave),
          ),
          const SizedBox(height: 4),
          Text(
            'No se realizó ningún cobro y tu saldo se conserva.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: marca.textoSuave,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (fueraDeZona || distancia is num || requerido is num) ...<Widget>[
            const SizedBox(height: 18),
            TarjetaSimert(
              relleno: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (fueraDeZona) const MapaZonaSimert(dentro: false),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: <Widget>[
                        if (distancia is num)
                          FilaValor(
                            etiqueta: 'Tramo más cercano',
                            valor: 'a ${distancia.round()} m (máx. 15 m)',
                          ),
                        if (requerido is num)
                          FilaValor(
                            etiqueta: 'Se requiere',
                            valor: formatoMoneda(requerido.toInt()),
                          ),
                        if (distancia is! num && requerido is! num)
                          FilaValor(
                            etiqueta: 'Tramo más cercano',
                            valor: 'fuera del margen',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          const TituloSeccion(
            titulo: 'Otros motivos de rechazo',
            mayusculas: true,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final MapEntry<String, String> motivo in _motivos.entries)
                if (motivo.key != error.codigo)
                  Chip(
                    label: Text(motivo.value),
                    visualDensity: VisualDensity.compact,
                  ),
            ],
          ),
        ],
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
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: <Widget>[
            const MapaZonaSimert(dentro: true, etiqueta: 'Zonas SIMERT'),
            const SizedBox(height: 16),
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
          '${formatoDuracionCorta(Duration(minutes: zona.maximoMinutos))} · '
          '${zona.graciaMinutos} min de gracia',
          style: tema.textTheme.bodySmall?.copyWith(
            color: context.marca.textoSuave,
          ),
        ),
        VistaAsincrona<List<Tramo>>(
          valor: tramos,
          datos: (lista) => Column(
            children: <Widget>[
              for (final Tramo tramo in lista)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.place_outlined,
                    color: context.marca.rojo,
                  ),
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
