import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../datos/api/configuracion_api.dart';
import '../datos/api/error_api.dart';
import '../datos/api/simert_api.dart';
import '../modelos/billetera.dart';
import '../modelos/catalogo.dart';
import '../modelos/fiscalizacion.dart';
import '../modelos/json.dart';
import '../modelos/parqueo.dart';
import '../modelos/usuario.dart';
import '../modelos/vehiculo.dart';
import '../servicios/almacen_sesion.dart';
import '../servicios/lector_nfc.dart';
import '../servicios/selector_foto.dart';
import '../servicios/ubicacion.dart';

// ------------------------------------------------------------- Modo demo

/// `flutter run --dart-define=SIMERT_DEMO=true` arranca en modo demostración.
const bool modoDemoAlCompilar = bool.fromEnvironment('SIMERT_DEMO');

/// Interruptor global del modo demostración (servidor en memoria, NFC, GPS
/// y cámara simulados). Al cambiarlo se recrea el `ProviderScope` completo.
final ValueNotifier<bool> notificadorModoDemo = ValueNotifier<bool>(
  modoDemoAlCompilar,
);

/// `true` dentro del `ProviderScope` del modo demo.
final Provider<bool> modoDemoProvider = Provider<bool>((ref) => false);

/// Credenciales sembradas en el servidor demo.
abstract final class CredencialesDemo {
  static const String conductor = '1104567890';
  static const String controlador = '1100000001';
  static const String contrasena = 'simert2026';
}

// ------------------------------------------------------------ Infraestructura

final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: urlBaseApi(),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );
});

final Provider<SimertApi> apiProvider = Provider<SimertApi>(
  (ref) => SimertApi(ref.watch(dioProvider)),
);

final Provider<AlmacenSesion> almacenSesionProvider = Provider<AlmacenSesion>(
  (ref) => kIsWeb ? AlmacenSesionMemoria() : AlmacenSesionSeguro(),
);

final Provider<LectorNfc> lectorNfcProvider = Provider<LectorNfc>(
  (ref) => LectorNfcNativo(),
);

final Provider<ServicioUbicacion> ubicacionProvider =
    Provider<ServicioUbicacion>((ref) => ServicioUbicacionGps());

final Provider<SelectorFoto> selectorFotoProvider = Provider<SelectorFoto>(
  (ref) => SelectorFotoCamara(),
);

// -------------------------------------------------------------------- Sesión

/// Sesión autenticada (`SesionAuth`) o `null` si hay que iniciar sesión.
class ControladorSesion extends AsyncNotifier<SesionAuth?> {
  SimertApi get _api => ref.read(apiProvider);

  AlmacenSesion get _almacen => ref.read(almacenSesionProvider);

  @override
  Future<SesionAuth?> build() async {
    _api.alCambiarSesion = _alCambiarSesion;
    final String? refresh = await _almacen.leerRefreshToken();
    if (refresh == null) {
      return null;
    }
    try {
      final SesionAuth sesion = await _api.restaurarSesion(refresh);
      await _almacen.guardarRefreshToken(sesion.refreshToken);
      return sesion;
    } on ErrorApi catch (error) {
      if (!error.sinConexion) {
        await _almacen.borrar();
      }
      return null;
    }
  }

  void _alCambiarSesion(SesionAuth? sesion) {
    if (sesion == null) {
      _almacen.borrar();
    } else {
      _almacen.guardarRefreshToken(sesion.refreshToken);
    }
    state = AsyncData<SesionAuth?>(sesion);
  }

  Future<SesionAuth> iniciarSesion({
    required String identificacion,
    required String contrasena,
  }) async {
    final SesionAuth sesion = await _api.iniciarSesion(
      identificacion: identificacion,
      contrasena: contrasena,
    );
    await _almacen.guardarRefreshToken(sesion.refreshToken);
    state = AsyncData<SesionAuth?>(sesion);
    return sesion;
  }

  Future<SesionAuth> registrar({
    required String identificacion,
    required String nombres,
    required String apellidos,
    required String contrasena,
    String? email,
  }) async {
    final SesionAuth sesion = await _api.registrar(
      identificacion: identificacion,
      nombres: nombres,
      apellidos: apellidos,
      contrasena: contrasena,
      email: email,
    );
    await _almacen.guardarRefreshToken(sesion.refreshToken);
    state = AsyncData<SesionAuth?>(sesion);
    return sesion;
  }

  Future<void> cerrarSesion() async {
    _api.sesion = null;
    await _almacen.borrar();
    state = const AsyncData<SesionAuth?>(null);
  }
}

final AsyncNotifierProvider<ControladorSesion, SesionAuth?> sesionProvider =
    AsyncNotifierProvider<ControladorSesion, SesionAuth?>(
      ControladorSesion.new,
    );

/// Usuario autenticado; los datos por usuario se recalculan cuando cambia.
final Provider<Usuario?> usuarioProvider = Provider<Usuario?>(
  (ref) => ref.watch(sesionProvider).value?.usuario,
);

String _usuarioId(Ref ref) {
  final Usuario? usuario = ref.watch(usuarioProvider);
  if (usuario == null) {
    throw const ErrorApi(
      mensaje: 'Tu sesión terminó. Vuelve a ingresar.',
      codigo: 'NO_AUTENTICADO',
      estadoHttp: 401,
    );
  }
  return usuario.id;
}

// ------------------------------------------------------------------ Conductor

final FutureProvider<List<Vehiculo>> vehiculosProvider =
    FutureProvider<List<Vehiculo>>((ref) {
      _usuarioId(ref);
      return ref.read(apiProvider).listarVehiculos();
    });

/// Vehículo elegido para parquear ("Cambiar" en el inicio). Si el conductor
/// no eligió, se toma el primero con sticker activo.
class ControladorVehiculoSeleccionado extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(usuarioProvider);
    return null;
  }

  void seleccionar(String vehiculoId) => state = vehiculoId;
}

final NotifierProvider<ControladorVehiculoSeleccionado, String?>
vehiculoElegidoProvider =
    NotifierProvider<ControladorVehiculoSeleccionado, String?>(
      ControladorVehiculoSeleccionado.new,
    );

final Provider<Vehiculo?> vehiculoSeleccionadoProvider = Provider<Vehiculo?>((
  ref,
) {
  final List<Vehiculo> vehiculos =
      ref.watch(vehiculosProvider).value ?? const <Vehiculo>[];
  final String? elegido = ref.watch(vehiculoElegidoProvider);
  for (final Vehiculo vehiculo in vehiculos) {
    if (vehiculo.id == elegido) {
      return vehiculo;
    }
  }
  for (final Vehiculo vehiculo in vehiculos) {
    if (vehiculo.tieneStickerActivo) {
      return vehiculo;
    }
  }
  return vehiculos.isEmpty ? null : vehiculos.first;
});

final FutureProvider<Billetera> billeteraProvider = FutureProvider<Billetera>((
  ref,
) {
  _usuarioId(ref);
  return ref.read(apiProvider).obtenerBilletera();
});

final FutureProvider<SesionParqueo?> parqueoActivoProvider =
    FutureProvider<SesionParqueo?>((ref) {
      _usuarioId(ref);
      return ref.read(apiProvider).parqueoActivo();
    });

// ------------------------------------------------------------------- Catálogo

final FutureProvider<List<Zona>> zonasProvider = FutureProvider<List<Zona>>(
  (ref) => ref.read(apiProvider).listarZonas(),
);

final tramosProvider = FutureProvider.family<List<Tramo>, String>(
  (ref, zonaCodigo) => ref.read(apiProvider).listarTramos(zonaCodigo),
);

/// Tramo (y su zona) cuya geocerca contiene la posición, como indicación
/// previa al `POST /parqueos`. `null` si no está en ninguna. La validación
/// que cuenta es la del servidor (PostGIS, margen de 15 m).
final tramoLocalProvider =
    FutureProvider.family<
      ({Zona zona, Tramo tramo})?,
      ({double latitud, double longitud})
    >((ref, punto) async {
      final List<Zona> zonas = await ref.watch(zonasProvider.future);
      for (final Zona zona in zonas) {
        final List<Tramo> tramos = await ref.watch(
          tramosProvider(zona.codigo).future,
        );
        for (final Tramo tramo in tramos) {
          if (tramo.contiene(punto.latitud, punto.longitud)) {
            return (zona: zona, tramo: tramo);
          }
        }
      }
      return null;
    });

// ---------------------------------------------------------------- Controlador

final FutureProvider<ResumenFiscalizacion> resumenFiscalizacionProvider =
    FutureProvider<ResumenFiscalizacion>((ref) {
      _usuarioId(ref);
      return ref.read(apiProvider).resumenFiscalizacion();
    });

final FutureProvider<Pagina<Verificacion>> verificacionesRecientesProvider =
    FutureProvider<Pagina<Verificacion>>((ref) {
      _usuarioId(ref);
      return ref.read(apiProvider).listarVerificaciones(limite: 10);
    });

final FutureProvider<Pagina<Infraccion>> infraccionesProvider =
    FutureProvider<Pagina<Infraccion>>((ref) {
      _usuarioId(ref);
      return ref.read(apiProvider).listarInfracciones();
    });

/// Boletas de los vehículos del conductor (Res. 33-A-2025, Art. 11):
/// `GET /infracciones?placa=` por cada placa vinculada, de la más reciente a
/// la más antigua.
final FutureProvider<List<Infraccion>>
multasProvider = FutureProvider<List<Infraccion>>((ref) async {
  _usuarioId(ref);
  final List<Vehiculo> vehiculos = await ref.watch(vehiculosProvider.future);
  final SimertApi api = ref.read(apiProvider);
  final List<Pagina<Infraccion>> paginas = await Future.wait(
    <Future<Pagina<Infraccion>>>[
      for (final Vehiculo v in vehiculos) api.infraccionesPorPlaca(v.placa),
    ],
  );
  return <Infraccion>[for (final Pagina<Infraccion> p in paginas) ...p.items]
    ..sort((a, b) => b.creadaEn.compareTo(a.creadaEn));
});

/// "Avisarme 10 min antes de vencer" (pantalla 6 del PDF). Vive en memoria
/// mientras la app está abierta.
class ControladorAvisoVencimiento extends Notifier<bool> {
  @override
  bool build() => true;

  void cambiar(bool valor) => state = valor;
}

final NotifierProvider<ControladorAvisoVencimiento, bool>
avisoVencimientoProvider =
    NotifierProvider<ControladorAvisoVencimiento, bool>(
      ControladorAvisoVencimiento.new,
    );

// ---------------------------------------------------------------- Navegación

/// Pestaña visible de un rol; las pantallas apiladas la cambian para
/// volver, por ejemplo, de "Confirmar parqueo" a "Mi parqueo".
class ControladorPestana extends Notifier<int> {
  @override
  int build() {
    ref.watch(usuarioProvider);
    return 0;
  }

  void ir(int indice) => state = indice;
}

/// Pestañas del conductor.
abstract final class PestanaConductor {
  static const int inicio = 0;
  static const int parqueo = 1;
  static const int saldo = 2;
  static const int multas = 3;
  static const int vehiculos = 4;
}

final NotifierProvider<ControladorPestana, int> pestanaConductorProvider =
    NotifierProvider<ControladorPestana, int>(ControladorPestana.new);

final NotifierProvider<ControladorPestana, int> pestanaControladorProvider =
    NotifierProvider<ControladorPestana, int>(ControladorPestana.new);

/// Vuelve a la raíz de la app y muestra [pestana] del conductor.
void irAPestanaConductor(BuildContext context, WidgetRef ref, int pestana) {
  ref.read(pestanaConductorProvider.notifier).ir(pestana);
  Navigator.of(context).popUntil((ruta) => ruta.isFirst);
}
