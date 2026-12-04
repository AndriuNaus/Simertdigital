import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../modelos/vehiculo.dart';
import '../../widgets/etiqueta_suave.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_vincular_vehiculo.dart';

/// Pantalla 9 del PDF — Mis vehículos (`GET /vehiculos`).
///
/// "Revocar" y "Reemplazar sticker" no están al alcance del conductor: el
/// `DELETE /vehiculos/{id}/nfc` es solo de administración. "Principal" no
/// existe en el contrato; aquí se marca el vehículo elegido para parquear,
/// que vive solo en la app.
class PantallaMisVehiculos extends ConsumerWidget {
  const PantallaMisVehiculos({super.key});

  void _agregar(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaVincularVehiculo()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final AsyncValue<List<Vehiculo>> vehiculos = ref.watch(vehiculosProvider);
    final Vehiculo? seleccionado = ref.watch(vehiculoSeleccionadoProvider);

    return CuerpoPantalla(
      alRefrescar: () async {
        ref.invalidate(vehiculosProvider);
        await esperarSinError(ref.read(vehiculosProvider.future));
      },
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Mis vehículos',
                style: tema.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton.filled(
              tooltip: 'Registrar vehículo',
              onPressed: () => _agregar(context),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 16),
        VistaAsincrona<List<Vehiculo>>(
          valor: vehiculos,
          alReintentar: () => ref.invalidate(vehiculosProvider),
          datos: (lista) => lista.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Text('Aún no registras ningún vehículo.'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => _agregar(context),
                          child: const Text('Registrar mi vehículo'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final Vehiculo vehiculo in lista) ...<Widget>[
                      _TarjetaVehiculo(
                        vehiculo: vehiculo,
                        seleccionado: vehiculo.id == seleccionado?.id,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
        ),
        Card(
          color: esquema.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.info_outline, color: esquema.onTertiaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '¿Se despegó o dañó tu sticker? Solo la Dirección de '
                    'Tránsito puede revocarlo para que nadie lo use. Acércate '
                    'con tu matrícula y te entregarán uno nuevo para '
                    'vincularlo aquí.',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: esquema.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TarjetaVehiculo extends ConsumerWidget {
  const _TarjetaVehiculo({required this.vehiculo, required this.seleccionado});

  final Vehiculo vehiculo;
  final bool seleccionado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final NfcVinculo? nfc = vehiculo.nfc;

    return Card(
      shape: seleccionado
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: esquema.primary, width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vehiculo.placa,
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(vehiculo.descripcion),
                  ],
                ),
                if (seleccionado)
                  const EtiquetaSuave(
                    icono: Icons.local_parking,
                    texto: 'Para parquear',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Icon(
                  nfc?.activo ?? false ? Icons.verified_outlined : Icons.nfc,
                  color: nfc?.activo ?? false ? esquema.primary : esquema.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nfc == null
                        ? 'Sin sticker vinculado'
                        : nfc.activo
                        ? 'Sticker NFC · Activo\nCódigo impreso: ${nfc.codigoImpreso}'
                        : 'Sticker revocado'
                              '${nfc.motivoRevocacion == null ? '' : ': ${nfc.motivoRevocacion}'}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: <Widget>[
                if (!(nfc?.activo ?? false))
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PantallaVincularVehiculo(
                          vehiculoExistente: vehiculo,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.nfc),
                    label: const Text('Vincular sticker'),
                  ),
                if (!seleccionado && vehiculo.tieneStickerActivo)
                  OutlinedButton(
                    onPressed: () => ref
                        .read(vehiculoElegidoProvider.notifier)
                        .seleccionar(vehiculo.id),
                    child: const Text('Usar para parquear'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
