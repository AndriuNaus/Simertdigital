import 'package:dio/dio.dart';

import '../../modelos/json.dart';

/// Error de la API con el sobre único de `docs/CONVENCIONES.md` §6:
/// `{"error": {codigo, mensaje, detalle, trace_id}}`.
///
/// [codigo] es el identificador estable del catálogo cerrado
/// (`FUERA_DE_GEOCERCA`, `SALDO_INSUFICIENTE`…). Si no hubo respuesta del
/// servidor (sin red, tiempo agotado) [sinConexion] es `true` y [codigo] es
/// `null`: la app no inventa códigos fuera del contrato.
class ErrorApi implements Exception {
  const ErrorApi({
    required this.mensaje,
    this.codigo,
    this.detalle = const <String, dynamic>{},
    this.traceId,
    this.estadoHttp,
    this.sinConexion = false,
  });

  factory ErrorApi.desdeDio(DioException error) {
    final Response<dynamic>? respuesta = error.response;
    if (respuesta == null) {
      return const ErrorApi(
        mensaje:
            'No hay conexión con el servidor municipal. '
            'Revisa tu internet e inténtalo de nuevo.',
        sinConexion: true,
      );
    }
    final Object? cuerpo = respuesta.data;
    if (cuerpo is Map && cuerpo['error'] is Map) {
      final Json sobre = (cuerpo['error'] as Map).cast<String, dynamic>();
      return ErrorApi(
        codigo: sobre['codigo'] as String?,
        mensaje: (sobre['mensaje'] as String?) ?? 'Ocurrió un error.',
        detalle:
            (sobre['detalle'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{},
        traceId: sobre['trace_id'] as String?,
        estadoHttp: respuesta.statusCode,
      );
    }
    return ErrorApi(
      mensaje: 'El servidor respondió con un error (${respuesta.statusCode}).',
      estadoHttp: respuesta.statusCode,
    );
  }

  final String? codigo;
  final String mensaje;
  final Json detalle;
  final String? traceId;
  final int? estadoHttp;
  final bool sinConexion;

  bool get noAutenticado => estadoHttp == 401 || codigo == 'NO_AUTENTICADO';

  @override
  String toString() => 'ErrorApi($codigo, $estadoHttp): $mensaje';
}

/// Mensaje para mostrar al usuario a partir de cualquier error.
String mensajeDeError(Object error) {
  if (error is ErrorApi) {
    return error.traceId == null
        ? error.mensaje
        : '${error.mensaje} (ref. ${error.traceId})';
  }
  return 'Ocurrió un error inesperado.';
}
