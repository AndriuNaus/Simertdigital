import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../modelos/billetera.dart';
import '../../modelos/catalogo.dart';
import '../../modelos/parqueo.dart';
import '../../modelos/usuario.dart';
import '../../modelos/vehiculo.dart';
import '../../servicios/ubicacion.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/insignia_estado.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';
import '../pantalla_perfil.dart';
import 'pantalla_iniciar_parqueo.dart';
import 'pantalla_vincular_vehiculo.dart';

/// Posición del teléfono para el mapa del inicio (indicativa; la geocerca
/// que cuenta la valida el servidor al iniciar).
final FutureProvider<PosicionGps> posicionInicioProvider =
    FutureProvider<PosicionGps>(
      (ref) => ref.read(ubicacionProvider).posicionActual(),
    );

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
      ..invalidate(zonasProvider)
      ..invalidate(posicionInicioProvider);
    await Future.wait(<Future<void>>[
      esperarSinError(ref.read(billeteraProvider.future)),
      esperarSinError(ref.read(vehiculosProvider.future)),
      esperarSinError(ref.read(parqueoActivoProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Usuario? usuario = ref.watch(usuarioProvider);
    final AsyncValue<List<Vehiculo>> vehiculos = ref.watch(vehiculosProvider);
    final AsyncValue<SesionParqueo?> parqueo = ref.watch(parqueoActivoProvider);
    final Vehiculo? vehiculo = ref.watch(vehiculoSeleccionadoProvider);
    final SesionParqueo? sesion = parqueo.value;
    final AppLocalizations l = AppLocalizations.of(context);

    return LienzoSimert(
      cabeceraFija: false,
      respetarInferior: false,
      alRefrescar: () => _refrescar(ref),
      cabecera: CabeceraSimert(
        supertitulo: l.inicioMarca,
        titulo: l.inicioSaludo(usuario?.primerNombre ?? ''),
        tituloGrande: true,
        acciones: <Widget>[
          BotonCabecera(
            icono: Icons.person_outline,
            tooltip: l.inicioMiCuenta,
            alPresionar: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PantallaPerfil()),
            ),
          ),
        ],
        debajo: const _TarjetaSaldo(),
      ),
      children: <Widget>[
        VistaAsincrona<List<Vehiculo>>(
          valor: vehiculos,
          alReintentar: () => ref.invalidate(vehiculosProvider),
          datos: (lista) => lista.isEmpty
              ? const _SinVehiculos()
              : _TarjetaVehiculo(vehiculo: vehiculo!, total: lista.length),
        ),
        const SizedBox(height: 14),
        VistaAsincrona<SesionParqueo?>(
          valor: parqueo,
          alReintentar: () => ref.invalidate(parqueoActivoProvider),
          datos: (activa) => activa != null
              ? _TarjetaParqueoActivo(sesion: activa)
              : const _TarjetaMapa(),
        ),
        const SizedBox(height: 18),
        if (parqueo.hasValue && sesion == null)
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
            icon: const Icon(Icons.contactless_outlined),
            label: Text(l.iniciarParqueo),
          )
        else if (sesion != null)
          FilledButton.icon(
            onPressed: () =>
                irAPestanaConductor(context, ref, PestanaConductor.parqueo),
            icon: const Icon(Icons.timer_outlined),
            label: Text(l.inicioVerMiParqueo),
          ),
        if (vehiculo != null && !vehiculo.tieneStickerActivo) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            l.inicioNecesitaSticker(vehiculo.placa),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
          ),
        ],
        const SizedBox(height: 16),
        const _Tarifas(),
      ],
    );
  }
}

/// Tarjeta amarilla del saldo dentro de la cabecera.
class _TarjetaSaldo extends ConsumerWidget {
  const _TarjetaSaldo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AsyncValue<Billetera> billetera = ref.watch(billeteraProvider);
    final AppLocalizations l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: BoxDecoration(
        color: marca.amarillo,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.inicioSaldoDisponible,
                  style: tema.textTheme.labelLarge?.copyWith(
                    color: marca.sobreAmarillo,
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
                  style: tema.textTheme.headlineLarge?.copyWith(
                    color: marca.sobreAmarillo,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: EstilosBoton.compactoNegro(context),
            onPressed: () =>
                irAPestanaConductor(context, ref, PestanaConductor.saldo),
            child: Text(l.inicioRecargar),
          ),
        ],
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
    final AppLocalizations l = AppLocalizations.of(context);
    final String? elegido = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l.inicioElegirVehiculo,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final Vehiculo v in lista)
              ListTile(
                leading: const IconoCuadrado(
                  icono: Icons.directions_car_filled_outlined,
                  tamano: 40,
                ),
                title: Text(
                  v.placa,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  v.tieneStickerActivo
                      ? l.inicioVehiculoConSticker('${v.marca} ${v.modelo}')
                      : l.inicioVehiculoSinSticker('${v.marca} ${v.modelo}'),
                ),
                trailing: v.id == vehiculo.id
                    ? Icon(Icons.check_circle, color: context.marca.verde)
                    : null,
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
    final SimertMarca marca = context.marca;
    final AppLocalizations l = AppLocalizations.of(context);
    final String descripcion = '${vehiculo.marca} ${vehiculo.modelo}';
    return TarjetaSimert(
      child: Row(
        children: <Widget>[
          const IconoCuadrado(icono: Icons.directions_car_filled_outlined),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  vehiculo.placa,
                  style: tema.textTheme.titleLarge?.copyWith(letterSpacing: 1),
                ),
                Text(
                  vehiculo.tieneStickerActivo
                      ? l.inicioVehiculoConSticker(descripcion)
                      : l.inicioVehiculoSinSticker(descripcion),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: marca.textoSuave,
                  ),
                ),
              ],
            ),
          ),
          if (total > 1)
            TextButton(
              onPressed: () => _cambiar(context, ref),
              child: Text(l.inicioCambiar),
            ),
        ],
      ),
    );
  }
}

class _SinVehiculos extends StatelessWidget {
  const _SinVehiculos();

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final AppLocalizations l = AppLocalizations.of(context);
    return TarjetaSimert(
      relleno: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Align(
            alignment: Alignment.centerLeft,
            child: IconoCuadrado(icono: Icons.directions_car_filled_outlined),
          ),
          const SizedBox(height: 12),
          Text(l.inicioRegistraVehiculo, style: tema.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            l.inicioRegistraVehiculoAyuda,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: context.marca.textoSuave,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PantallaVincularVehiculo(),
              ),
            ),
            icon: const Icon(Icons.add),
            label: Text(l.inicioRegistrarMiVehiculo),
          ),
        ],
      ),
    );
  }
}

/// Mapa con la zona y la posición del teléfono (indicativo).
class _TarjetaMapa extends ConsumerWidget {
  const _TarjetaMapa();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AsyncValue<PosicionGps> posicion = ref.watch(posicionInicioProvider);
    final PosicionGps? punto = posicion.value;
    final AsyncValue<({Zona zona, Tramo tramo})?>? tramo = punto == null
        ? null
        : ref.watch(
            tramoLocalProvider((
              latitud: punto.latitud,
              longitud: punto.longitud,
            )),
          );
    final ({Zona zona, Tramo tramo})? dentro = tramo?.value;
    final AppLocalizations l = AppLocalizations.of(context);

    final (IconData icono, Color color, String texto) = switch (posicion) {
      AsyncError() => (
        Icons.location_off_outlined,
        marca.textoSuave,
        l.inicioUbicacionApagada,
      ),
      AsyncData() when tramo?.isLoading ?? true => (
        Icons.my_location,
        marca.textoSuave,
        l.inicioBuscandoZona,
      ),
      AsyncData() when dentro != null => (
        Icons.check,
        marca.verdeTexto,
        l.inicioDentroZona,
      ),
      AsyncData() => (
        Icons.info_outline,
        marca.textoSuave,
        l.inicioFueraZona,
      ),
      _ => (Icons.my_location, marca.textoSuave, l.inicioUbicando),
    };

    return TarjetaSimert(
      relleno: EdgeInsets.zero,
      alTocar: posicion.hasError
          ? () => ref.invalidate(posicionInicioProvider)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MapaZonaSimert(
            dentro: dentro != null || punto == null,
            etiqueta: dentro == null
                ? null
                : 'Zona ${dentro.zona.codigo} · ${dentro.zona.nombre}',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: <Widget>[
                Icon(icono, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    texto,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (punto != null)
                  Text(
                    '± ${punto.precisionM.round()} m',
                    style: tema.textTheme.labelMedium?.copyWith(
                      color: marca.textoSuave,
                    ),
                  ),
              ],
            ),
          ),
        ],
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
    final SimertMarca marca = context.marca;
    final AppLocalizations l = AppLocalizations.of(context);
    return TarjetaSimert(
      destacada: true,
      alTocar: () =>
          irAPestanaConductor(context, ref, PestanaConductor.parqueo),
      child: Row(
        children: <Widget>[
          IconoCuadrado(
            icono: Icons.timer_outlined,
            fondo: marca.aviso,
            color: marca.sobreAviso,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.inicioParqueoActivo(sesion.placa),
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l.inicioParqueoActivoDetalle(
                    sesion.zonaCodigo,
                    sesion.tramoNombre,
                    formatoHora(sesion.venceEn),
                  ),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: marca.textoSuave,
                  ),
                ),
              ],
            ),
          ),
          InsigniaEstado(estado: sesion.estadoFiscal, densa: true),
        ],
      ),
    );
  }
}

/// Tarifas vigentes desde `GET /zonas` (Ordenanza del SIMERT de Loja).
class _Tarifas extends ConsumerWidget {
  const _Tarifas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final List<Zona> zonas = ref.watch(zonasProvider).value ?? const <Zona>[];
    final AppLocalizations l = AppLocalizations.of(context);
    if (zonas.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TituloSeccion(titulo: l.inicioZonasTarifadas, mayusculas: true),
        for (final Zona zona in zonas)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              l.inicioTarifaZona(
                zona.codigo,
                formatoMoneda(zona.tarifaBloqueCentavos),
                zona.bloqueMinutos,
                formatoDuracionCorta(Duration(minutes: zona.maximoMinutos)),
              ),
              style: tema.textTheme.bodySmall?.copyWith(
                color: marca.textoSuave,
              ),
            ),
          ),
        Text(
          l.inicioMargenGps,
          style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
        ),
      ],
    );
  }
}
