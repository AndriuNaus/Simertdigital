import 'package:geolocator/geolocator.dart';

/// Posición GPS con su precisión horizontal (`precision_m` del contrato).
class PosicionGps {
  const PosicionGps({
    required this.latitud,
    required this.longitud,
    required this.precisionM,
  });

  final double latitud;
  final double longitud;
  final double precisionM;
}

/// Error de ubicación con un mensaje listo para el usuario.
class ErrorUbicacion implements Exception {
  const ErrorUbicacion(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Puerto de GPS. La geocerca se valida en el servidor con PostGIS; la app
/// solo envía la posición y la precisión.
abstract interface class ServicioUbicacion {
  Future<PosicionGps> posicionActual();
}

/// Implementación con `geolocator`.
class ServicioUbicacionGps implements ServicioUbicacion {
  @override
  Future<PosicionGps> posicionActual() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ErrorUbicacion('Activa la ubicación del teléfono.');
    }
    LocationPermission permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied ||
        permiso == LocationPermission.deniedForever) {
      throw const ErrorUbicacion(
        'Sin permiso de ubicación no se puede validar la zona tarifada.',
      );
    }
    final Position posicion = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return PosicionGps(
      latitud: posicion.latitude,
      longitud: posicion.longitude,
      precisionM: posicion.accuracy,
    );
  }
}
