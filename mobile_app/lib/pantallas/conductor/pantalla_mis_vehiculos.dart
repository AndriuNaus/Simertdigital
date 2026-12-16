import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../modelos/vehiculo.dart';
import '../../tema/tema_app.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_vincular_vehiculo.dart';

/// Pantalla 9 del PDF — Mis vehículos (`GET /vehiculos`).
///
/// "Revocar" y "Reemplazar sticker" no están al alcance del conductor: el
/// `DELETE /vehiculos/{id}/nfc` es solo de administración. "Principal" es el
/// vehículo elegido para parquear, que vive solo en la app.
class PantallaMisVehiculos extends ConsumerWidget {
  const PantallaMisVehiculos({super.key});

  void _agregar(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaVincularVehiculo()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Vehiculo>> vehiculos = ref.watch(vehiculosProvider);
    final Vehiculo? seleccionado = ref.watch(vehiculoSeleccionadoProvider);

    return LienzoSimert(
      cabeceraFija: false,
      respetarInferior: false,
      alRefrescar: () async {
        ref.invalidate(vehiculosProvider);
        await esperarSinError(ref.read(vehiculosProvider.future));
      },
      cabecera: CabeceraSimert(
        titulo: 'Mis vehículos',
        acciones: <Widget>[
          BotonCabecera(
            icono: Icons.add,
            tooltip: 'Registrar vehículo',
            alPresionar: () => _agregar(context),
          ),
        ],
      ),
      children: <Widget>[
        VistaAsincrona<List<Vehiculo>>(
          valor: vehiculos,
          alReintentar: () => ref.invalidate(vehiculosProvider),
          datos: (lista) => lista.isEmpty
              ? TarjetaSimert(
                  relleno: const EdgeInsets.all(20),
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
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final Vehiculo vehiculo in lista) ...<Widget>[
                      _TarjetaVehiculo(
                        vehiculo: vehiculo,
                        principal: vehiculo.id == seleccionado?.id,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
        ),
        const AvisoSimert(
          icono: Icons.info_outline,
          child: Text(
            '¿Se despegó o dañó tu sticker? Solo la Dirección de Tránsito '
            'puede revocarlo para que nadie lo use. Acércate con tu matrícula '
            'y te entregarán uno nuevo para vincularlo aquí.',
          ),
        ),
      ],
    );
  }
}

class _TarjetaVehiculo extends ConsumerWidget {
  const _TarjetaVehiculo({required this.vehiculo, required this.principal});

  final Vehiculo vehiculo;
  final bool principal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final NfcVinculo? nfc = vehiculo.nfc;
    final bool activo = nfc?.activo ?? false;

    return TarjetaSimert(
      destacada: principal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconoCuadrado(
                icono: Icons.directions_car_filled_outlined,
                fondo: activo ? null : marca.tarjetaSuave,
                color: activo ? null : marca.textoSuave,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vehiculo.placa,
                      style: tema.textTheme.titleLarge?.copyWith(
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      activo
                          ? vehiculo.descripcion
                          : '${vehiculo.marca} ${vehiculo.modelo} · '
                                '${nfc == null ? 'Sin sticker' : 'Sticker revocado'}',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: marca.textoSuave,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Pildora(
                texto: principal
                    ? 'Principal'
                    : activo
                    ? 'Activo'
                    : 'Inactivo',
                resaltada: principal,
              ),
            ],
          ),
          if (activo) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: marca.tarjetaSuave,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.verified_user_outlined, color: marca.verdeTexto),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Sticker NFC seguro · Activo',
                          style: tema.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Código impreso: ${nfc!.codigoImpreso}',
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: marca.textoSuave,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else if (nfc?.motivoRevocacion != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Motivo: ${nfc!.motivoRevocacion}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: marca.textoSuave,
              ),
            ),
          ],
          if (vehiculo.exoneracion case final ExoneracionVehiculo exo)
            Padding(
              key: Key('exoneracion-${vehiculo.id}'),
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: <Widget>[
                  Icon(
                    exo.esDiscapacidad
                        ? Icons.accessible_rounded
                        : Icons.electric_car_outlined,
                    size: 20,
                    color: exo.vigente ? marca.verdeTexto : marca.textoSuave,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      exo.vigente
                          ? '${exo.etiqueta}: parqueo sin costo'
                                '${exo.esDiscapacidad ? ' (máx. 2 h)' : ''}'
                          : '${exo.etiqueta} vencido',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: marca.textoSuave,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (!activo || !principal) ...<Widget>[
            const SizedBox(height: 12),
            if (!activo)
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PantallaVincularVehiculo(vehiculoExistente: vehiculo),
                  ),
                ),
                icon: const Icon(Icons.contactless_outlined),
                label: const Text('Vincular sticker nuevo'),
              )
            else
              OutlinedButton(
                style: EstilosBoton.blanco(context),
                onPressed: () => ref
                    .read(vehiculoElegidoProvider.notifier)
                    .seleccionar(vehiculo.id),
                child: const Text('Usar para parquear'),
              ),
          ],
        ],
      ),
    );
  }
}

class _Pildora extends StatelessWidget {
  const _Pildora({required this.texto, required this.resaltada});

  final String texto;
  final bool resaltada;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: resaltada ? marca.rosa : marca.tarjetaSuave,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: tema.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: resaltada ? marca.sobreRosa : marca.textoSuave,
        ),
      ),
    );
  }
}
