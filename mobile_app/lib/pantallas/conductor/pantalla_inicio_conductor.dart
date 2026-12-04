import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../modelos/billetera.dart';
import '../../modelos/catalogo.dart';
import '../../modelos/estado_simert.dart';
import '../../modelos/parqueo.dart';
import '../../modelos/usuario.dart';
import '../../modelos/vehiculo.dart';
import '../../util/formato.dart';
import '../../widgets/etiqueta_suave.dart';
import '../../widgets/insignia_estado.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_iniciar_parqueo.dart';
import 'pantalla_vincular_vehiculo.dart';

/// Pantalla 3 del PDF — Inicio del conductor.
///
/// Datos: `GET /billetera`, `GET /vehiculos`, `GET /parqueos/activo` y
/// `GET /zonas`. "Iniciar parqueo" no lee el NFC: valida GPS y saldo.
class PantallaInicioConductor extends ConsumerWidget {
  const PantallaInicioConductor({super.key});

  Future<void> _refrescar(WidgetRef ref) async {
    ref
      ..invalidate(billeteraProvider)
      ..invalidate(vehiculosProvider)
      ..invalidate(parqueoActivoProvider)
      ..invalidate(zonasProvider);
    await Future.wait(<Future<void>>[
      esperarSinError(ref.read(billeteraProvider.future)),
      esperarSinError(ref.read(vehiculosProvider.future)),
      esperarSinError(ref.read(parqueoActivoProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;
    final Usuario? usuario = ref.watch(usuarioProvider);
    final AsyncValue<Billetera> billetera = ref.watch(billeteraProvider);
    final AsyncValue<List<Vehiculo>> vehiculos = ref.watch(vehiculosProvider);
    final AsyncValue<SesionParqueo?> parqueo = ref.watch(parqueoActivoProvider);
    final Vehiculo? vehiculo = ref.watch(vehiculoSeleccionadoProvider);

    return CuerpoPantalla(
      alRefrescar: () => _refrescar(ref),
      children: <Widget>[
        Text(
          'SIMERT DIGITAL · LOJA',
          style: textos.labelLarge?.copyWith(
            color: esquema.primary,
            letterSpacing: 1.2,
          ),
        ),
        Text(
          'Hola, ${usuario?.primerNombre ?? ''}',
          style: textos.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        _TarjetaSaldo(billetera: billetera),
        const SizedBox(height: 12),
        VistaAsincrona<List<Vehiculo>>(
          valor: vehiculos,
          alReintentar: () => ref.invalidate(vehiculosProvider),
          datos: (lista) => lista.isEmpty
              ? const _SinVehiculos()
              : _TarjetaVehiculo(vehiculo: vehiculo!, total: lista.length),
        ),
        const SizedBox(height: 12),
        VistaAsincrona<SesionParqueo?>(
          valor: parqueo,
          alReintentar: () => ref.invalidate(parqueoActivoProvider),
          datos: (sesion) => sesion != null
              ? _TarjetaParqueoActivo(sesion: sesion)
              : const _TarjetaZonas(),
        ),
        const SizedBox(height: 16),
        if (parqueo.value == null)
          FilledButton.icon(
            key: const Key('boton-iniciar-parqueo'),
            onPressed: vehiculo != null && vehiculo.tieneStickerActivo
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          PantallaIniciarParqueo(vehiculoId: vehiculo.id),
                    ),
                  )
                : null,
            icon: const Icon(Icons.local_parking),
            label: const Text('Iniciar parqueo'),
          ),
        if (vehiculo != null && !vehiculo.tieneStickerActivo) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            'Para parquear, ${vehiculo.placa} necesita un sticker NFC activo.',
            textAlign: TextAlign.center,
            style: textos.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _TarjetaSaldo extends ConsumerWidget {
  const _TarjetaSaldo({required this.billetera});

  final AsyncValue<Billetera> billetera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    return Card(
      color: esquema.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Saldo disponible',
                    style: tema.textTheme.labelLarge?.copyWith(
                      color: esquema.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    switch (billetera) {
                      AsyncData<Billetera>(:final Billetera value) =>
                        formatoMoneda(value.saldoCentavos),
                      AsyncError<Billetera>() => '—',
                      _ => '…',
                    },
                    key: const Key('saldo-inicio'),
                    style: tema.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: esquema.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: () =>
                  irAPestanaConductor(context, ref, PestanaConductor.saldo),
              child: const Text('Recargar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaVehiculo extends ConsumerWidget {
  const _TarjetaVehiculo({required this.vehiculo, required this.total});

  final Vehiculo vehiculo;
  final int total;

  Future<void> _cambiar(BuildContext context, WidgetRef ref) async {
    final List<Vehiculo> lista =
        ref.read(vehiculosProvider).value ?? const <Vehiculo>[];
    final String? elegido = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            for (final Vehiculo v in lista)
              ListTile(
                leading: const Icon(Icons.directions_car_outlined),
                title: Text(v.placa),
                subtitle: Text(
                  v.tieneStickerActivo
                      ? '${v.descripcion} · Sticker activo'
                      : '${v.descripcion} · Sin sticker activo',
                ),
                selected: v.id == vehiculo.id,
                onTap: () => Navigator.of(context).pop(v.id),
              ),
          ],
        ),
      ),
    );
    if (elegido != null) {
      ref.read(vehiculoElegidoProvider.notifier).seleccionar(elegido);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: esquema.secondaryContainer,
          foregroundColor: esquema.onSecondaryContainer,
          child: const Icon(Icons.directions_car_filled_outlined),
        ),
        title: Text(
          vehiculo.placa,
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        subtitle: Text(
          '${vehiculo.marca} ${vehiculo.modelo} · '
          '${vehiculo.tieneStickerActivo ? 'Sticker activo' : 'Sin sticker activo'}',
        ),
        trailing: total > 1
            ? TextButton(
                onPressed: () => _cambiar(context, ref),
                child: const Text('Cambiar'),
              )
            : null,
      ),
    );
  }
}

class _SinVehiculos extends StatelessWidget {
  const _SinVehiculos();

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Registra tu vehículo',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ingresa la placa y escanea una sola vez el sticker NFC del '
              'parabrisas. Después parqueas solo con tu ubicación.',
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PantallaVincularVehiculo(),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Registrar mi vehículo'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaParqueoActivo extends ConsumerWidget {
  const _TarjetaParqueoActivo({required this.sesion});

  final SesionParqueo sesion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const Icon(Icons.timer_outlined),
        title: Text(
          'Parqueo activo · ${sesion.placa}',
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          'Zona ${sesion.zonaCodigo} · ${sesion.tramoNombre}\n'
          'Vence a las ${formatoHora(sesion.venceEn)}',
        ),
        isThreeLine: true,
        trailing: InsigniaEstado(estado: sesion.estadoFiscal, densa: true),
        onTap: () =>
            irAPestanaConductor(context, ref, PestanaConductor.parqueo),
      ),
    );
  }
}

/// Tarifas vigentes desde `GET /zonas` (Ordenanza 050-2022).
class _TarjetaZonas extends ConsumerWidget {
  const _TarjetaZonas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final AsyncValue<List<Zona>> zonas = ref.watch(zonasProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Zonas tarifadas',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const InsigniaEstado(
                  estado: EstadoSimert.sinSesion,
                  densa: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            VistaAsincrona<List<Zona>>(
              valor: zonas,
              alReintentar: () => ref.invalidate(zonasProvider),
              datos: (lista) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final Zona zona in lista)
                    EtiquetaSuave(
                      icono: Icons.local_parking_outlined,
                      texto:
                          'Zona ${zona.codigo} · '
                          '${formatoMoneda(zona.tarifaBloqueCentavos)}/'
                          '${zona.bloqueMinutos} min · '
                          'máx. ${formatoDuracion(Duration(minutes: zona.maximoMinutos))}',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Al iniciar se valida tu ubicación GPS (margen de 15 m).',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
