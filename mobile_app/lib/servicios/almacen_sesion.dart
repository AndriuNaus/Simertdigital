import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda solo el `refresh_token` (7 días) para restaurar la sesión al abrir
/// la app. El `access_token` vive en memoria. Nunca se registra en logs.
abstract interface class AlmacenSesion {
  Future<String?> leerRefreshToken();

  Future<void> guardarRefreshToken(String token);

  Future<void> borrar();
}

class AlmacenSesionSeguro implements AlmacenSesion {
  AlmacenSesionSeguro([FlutterSecureStorage? almacen])
    : _almacen = almacen ?? const FlutterSecureStorage();

  static const String _clave = 'simert_refresh_token';

  final FlutterSecureStorage _almacen;

  @override
  Future<String?> leerRefreshToken() => _almacen.read(key: _clave);

  @override
  Future<void> guardarRefreshToken(String token) =>
      _almacen.write(key: _clave, value: token);

  @override
  Future<void> borrar() => _almacen.delete(key: _clave);
}

/// Almacén en memoria para pruebas y web.
class AlmacenSesionMemoria implements AlmacenSesion {
  String? _token;

  @override
  Future<String?> leerRefreshToken() async => _token;

  @override
  Future<void> guardarRefreshToken(String token) async => _token = token;

  @override
  Future<void> borrar() async => _token = null;
}
