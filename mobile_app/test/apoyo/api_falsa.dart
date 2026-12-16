import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Petición recibida por la API falsa.
class PeticionRegistrada {
  PeticionRegistrada(
    this.metodo,
    this.ruta,
    this.consulta,
    this.cabeceras,
    this.cuerpo,
  );

  final String metodo;
  final String ruta;
  final Map<String, dynamic> consulta;
  final Map<String, dynamic> cabeceras;
  final Object? cuerpo;

  String get clave => '$metodo $ruta';

  Map<String, dynamic> get json => (cuerpo! as Map).cast<String, dynamic>();
}

/// Respuesta de la API falsa: estado HTTP y cuerpo JSON. Con
/// [sinConexion] simula que el servidor no responde.
class RespuestaFalsa {
  const RespuestaFalsa(this.estado, [this.cuerpo]) : sinConexion = false;

  const RespuestaFalsa.sinConexion()
    : estado = 0,
      cuerpo = null,
      sinConexion = true;

  /// Sobre de error de CONVENCIONES §6.
  RespuestaFalsa.error(
    this.estado,
    String codigo,
    String mensaje, {
    Map<String, dynamic> detalle = const <String, dynamic>{},
  }) : cuerpo = <String, dynamic>{
         'error': <String, dynamic>{
           'codigo': codigo,
           'mensaje': mensaje,
           'detalle': detalle,
           'trace_id': '5d1c8a0f2b6e4c77',
         },
       },
       sinConexion = false;

  final int estado;
  final Object? cuerpo;
  final bool sinConexion;
}

typedef Manejador = RespuestaFalsa Function(PeticionRegistrada peticion);

/// `HttpClientAdapter` que responde desde un mapa `"METODO /ruta"`.
/// Las rutas no registradas devuelven 404 `NO_ENCONTRADO`.
class ApiFalsa implements HttpClientAdapter {
  ApiFalsa(this.rutas);

  final Map<String, Manejador> rutas;
  final List<PeticionRegistrada> peticiones = <PeticionRegistrada>[];

  List<PeticionRegistrada> de(String clave) =>
      peticiones.where((p) => p.clave == clave).toList();

  Dio crearDio() {
    return Dio(
      BaseOptions(
        baseUrl: 'http://api.prueba/v1',
        contentType: Headers.jsonContentType,
      ),
    )..httpClientAdapter = this;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions opciones,
    Stream<Uint8List>? cuerpo,
    Future<void>? cancelacion,
  ) async {
    final String ruta = opciones.uri.path.replaceFirst('/v1', '');
    Object? datos = opciones.data;
    if (datos is FormData) {
      datos = <String, dynamic>{
        for (final MapEntry<String, String> campo in datos.fields)
          campo.key: campo.value,
        for (final MapEntry<String, MultipartFile> archivo in datos.files)
          archivo.key: archivo.value.filename,
      };
    }
    final PeticionRegistrada peticion = PeticionRegistrada(
      opciones.method,
      ruta,
      opciones.uri.queryParameters,
      opciones.headers,
      datos,
    );
    peticiones.add(peticion);
    final Manejador? manejador = rutas[peticion.clave];
    final RespuestaFalsa respuesta = manejador == null
        ? RespuestaFalsa.error(
            404,
            'NO_ENCONTRADO',
            'Sin ruta ${peticion.clave}',
          )
        : manejador(peticion);
    if (respuesta.sinConexion) {
      throw DioException.connectionError(
        requestOptions: opciones,
        reason: 'Sin red (prueba)',
      );
    }
    return ResponseBody.fromString(
      respuesta.cuerpo == null ? '' : jsonEncode(respuesta.cuerpo),
      respuesta.estado,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Atajo: respuesta 200/201 con un JSON fijo.
Manejador responder(Object? cuerpo, {int estado = 200}) =>
    (_) => RespuestaFalsa(estado, cuerpo);
