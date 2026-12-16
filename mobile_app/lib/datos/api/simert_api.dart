import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../modelos/billetera.dart';
import '../../modelos/catalogo.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/json.dart';
import '../../modelos/parqueo.dart';
import '../../modelos/usuario.dart';
import '../../modelos/vehiculo.dart';
import 'error_api.dart';

/// Genera una `Idempotency-Key` (UUID v4) para una operación lógica. Se crea
/// una sola vez por intento del usuario y se reutiliza en los reintentos.
String nuevaClaveIdempotencia() => const Uuid().v4();

/// Cliente de la API REST según `docs/openapi.yaml` v1.1.0.
///
/// Es la única clase de la app que habla HTTP: las pantallas la usan a través
/// de los proveedores de Riverpod (`estado/proveedores.dart`). Agrega el
/// `Bearer` y, si el `access_token` venció (401), renueva una vez con
/// `POST /auth/refresh` y repite la petición.
class SimertApi {
  SimertApi(this._dio, {this.alCambiarSesion});

  final Dio _dio;

  /// Avisa cuando los tokens se renuevan o la sesión deja de ser válida.
  void Function(SesionAuth? sesion)? alCambiarSesion;

  /// Tokens vigentes; los fija el login y la renovación.
  SesionAuth? sesion;

  Future<Response<dynamic>> _enviar(
    String metodo,
    String ruta, {
    Object? cuerpo,
    Map<String, dynamic>? consulta,
    Map<String, String>? cabeceras,
    bool autenticada = true,
  }) async {
    Future<Response<dynamic>> intentar() {
      final String? token = sesion?.accessToken;
      return _dio.request<dynamic>(
        ruta,
        data: cuerpo,
        queryParameters: consulta,
        options: Options(
          method: metodo,
          headers: <String, dynamic>{
            ...?cabeceras,
            if (autenticada && token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );
    }

    try {
      return await intentar();
    } on DioException catch (error) {
      final ErrorApi errorApi = ErrorApi.desdeDio(error);
      if (autenticada && errorApi.noAutenticado && sesion != null) {
        await _renovarSesion();
        try {
          return await intentar();
        } on DioException catch (segundo) {
          throw ErrorApi.desdeDio(segundo);
        }
      }
      throw errorApi;
    }
  }

  Future<void> _renovarSesion() async {
    final String refresh = sesion!.refreshToken;
    try {
      final Response<dynamic> respuesta = await _dio.post<dynamic>(
        '/auth/refresh',
        data: <String, dynamic>{'refresh_token': refresh},
      );
      sesion = SesionAuth.desdeJson(_json(respuesta));
      alCambiarSesion?.call(sesion);
    } on DioException catch (error) {
      final ErrorApi errorApi = ErrorApi.desdeDio(error);
      if (errorApi.noAutenticado) {
        sesion = null;
        alCambiarSesion?.call(null);
      }
      throw errorApi;
    }
  }

  static Json _json(Response<dynamic> respuesta) =>
      (respuesta.data as Map).cast<String, dynamic>();

  // ---------------------------------------------------------------- Auth

  /// `POST /auth/login`.
  Future<SesionAuth> iniciarSesion({
    required String identificacion,
    required String contrasena,
  }) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/auth/login',
      autenticada: false,
      cuerpo: <String, dynamic>{
        'identificacion': identificacion,
        'contrasena': contrasena,
      },
    );
    return sesion = SesionAuth.desdeJson(_json(r));
  }

  /// `POST /auth/registro` (solo rol CONDUCTOR).
  Future<SesionAuth> registrar({
    required String identificacion,
    required String nombres,
    required String apellidos,
    required String contrasena,
    String? email,
  }) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/auth/registro',
      autenticada: false,
      cuerpo: <String, dynamic>{
        'identificacion': identificacion,
        'nombres': nombres,
        'apellidos': apellidos,
        if (email != null && email.isNotEmpty) 'email': email,
        'contrasena': contrasena,
      },
    );
    return sesion = SesionAuth.desdeJson(_json(r));
  }

  /// `POST /auth/recuperacion`: siempre responde 202.
  Future<void> solicitarRecuperacion({String? identificacion, String? email}) {
    return _enviar(
      'POST',
      '/auth/recuperacion',
      autenticada: false,
      cuerpo: <String, dynamic>{
        'identificacion': ?identificacion,
        if (identificacion == null) 'email': ?email,
      },
    );
  }

  /// `POST /auth/recuperacion/confirmar`.
  Future<void> confirmarRecuperacion({
    required String token,
    required String contrasenaNueva,
  }) {
    return _enviar(
      'POST',
      '/auth/recuperacion/confirmar',
      autenticada: false,
      cuerpo: <String, dynamic>{
        'token': token,
        'contrasena_nueva': contrasenaNueva,
      },
    );
  }

  /// `POST /auth/refresh` con un `refresh_token` guardado.
  Future<SesionAuth> restaurarSesion(String refreshToken) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/auth/refresh',
      autenticada: false,
      cuerpo: <String, dynamic>{'refresh_token': refreshToken},
    );
    return sesion = SesionAuth.desdeJson(_json(r));
  }

  /// `GET /auth/me`.
  Future<Usuario> usuarioActual() async =>
      Usuario.desdeJson(_json(await _enviar('GET', '/auth/me')));

  // ----------------------------------------------------------- Vehículos

  /// `GET /vehiculos`.
  Future<List<Vehiculo>> listarVehiculos() async {
    final Response<dynamic> r = await _enviar('GET', '/vehiculos');
    return leerLista(_json(r)['items'], Vehiculo.desdeJson);
  }

  /// `POST /vehiculos` (RF-01, paso 1).
  Future<Vehiculo> crearVehiculo(VehiculoCrear datos) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/vehiculos',
      cuerpo: datos.aJson(),
    );
    return Vehiculo.desdeJson(_json(r));
  }

  /// `GET /vehiculos/{vehiculo_id}`.
  Future<Vehiculo> obtenerVehiculo(String vehiculoId) async =>
      Vehiculo.desdeJson(_json(await _enviar('GET', '/vehiculos/$vehiculoId')));

  /// `POST /vehiculos/{vehiculo_id}/nfc` (RF-01, paso 2).
  Future<NfcVinculo> vincularNfc({
    required String vehiculoId,
    required String uid,
    required String codigoImpreso,
  }) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/vehiculos/$vehiculoId/nfc',
      cuerpo: <String, dynamic>{'uid': uid, 'codigo_impreso': codigoImpreso},
    );
    return NfcVinculo.desdeJson(_json(r));
  }

  // ----------------------------------------------------------- Billetera

  /// `GET /billetera`.
  Future<Billetera> obtenerBilletera() async =>
      Billetera.desdeJson(_json(await _enviar('GET', '/billetera')));

  /// `GET /billetera/movimientos`.
  Future<Pagina<MovimientoBilletera>> listarMovimientos({
    int limite = 20,
    String? cursor,
  }) async {
    final Response<dynamic> r = await _enviar(
      'GET',
      '/billetera/movimientos',
      consulta: <String, dynamic>{'limite': limite, 'cursor': ?cursor},
    );
    return Pagina.desdeJson(_json(r), MovimientoBilletera.desdeJson);
  }

  /// `POST /billetera/recargas` (RF-03): el servidor genera `SIM-XXXX`.
  Future<OrdenRecarga> crearOrdenRecarga(int montoCentavos) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/billetera/recargas',
      cuerpo: <String, dynamic>{'monto_centavos': montoCentavos},
    );
    return OrdenRecarga.desdeJson(_json(r));
  }

  /// `GET /billetera/recargas/{orden_id}`.
  Future<OrdenRecarga> obtenerOrdenRecarga(String ordenId) async =>
      OrdenRecarga.desdeJson(
        _json(await _enviar('GET', '/billetera/recargas/$ordenId')),
      );

  // ------------------------------------------------------------- Parqueo

  /// `POST /parqueos` (RF-02) con `Idempotency-Key`.
  Future<SesionParqueo> iniciarParqueo(
    SesionCrear datos, {
    required String claveIdempotencia,
  }) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/parqueos',
      cuerpo: datos.aJson(),
      cabeceras: <String, String>{'Idempotency-Key': claveIdempotencia},
    );
    return SesionParqueo.desdeJson(_json(r));
  }

  /// `GET /parqueos/activo`: `null` si no hay sesión vigente.
  Future<SesionParqueo?> parqueoActivo({String? vehiculoId}) async {
    final Response<dynamic> r = await _enviar(
      'GET',
      '/parqueos/activo',
      consulta: <String, dynamic>{'vehiculo_id': ?vehiculoId},
    );
    final Json? sesion = leerObjetoOpcional(_json(r)['sesion']);
    return sesion == null ? null : SesionParqueo.desdeJson(sesion);
  }

  /// `GET /parqueos/{sesion_id}`.
  Future<SesionParqueo> obtenerParqueo(String sesionId) async =>
      SesionParqueo.desdeJson(
        _json(await _enviar('GET', '/parqueos/$sesionId')),
      );

  /// `POST /parqueos/{sesion_id}/finalizar` con `Idempotency-Key`.
  Future<SesionParqueo> finalizarParqueo(
    String sesionId, {
    required String claveIdempotencia,
    double? latitud,
    double? longitud,
  }) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/parqueos/$sesionId/finalizar',
      cuerpo: <String, dynamic>{'latitud': ?latitud, 'longitud': ?longitud},
      cabeceras: <String, String>{'Idempotency-Key': claveIdempotencia},
    );
    return SesionParqueo.desdeJson(_json(r));
  }

  // ------------------------------------------------------- Fiscalización

  /// `GET /fiscalizacion/consulta`: exactamente uno de los tres parámetros.
  Future<ConsultaFiscal> consultarVehiculo({
    String? nfcUid,
    String? codigoImpreso,
    String? placa,
  }) async {
    assert(
      <String?>[nfcUid, codigoImpreso, placa].whereType<String>().length == 1,
      'Se envía exactamente uno de nfc_uid, codigo_impreso o placa.',
    );
    final Response<dynamic> r = await _enviar(
      'GET',
      '/fiscalizacion/consulta',
      consulta: <String, dynamic>{
        'nfc_uid': ?nfcUid,
        'codigo_impreso': ?codigoImpreso,
        'placa': ?placa,
      },
    );
    return ConsultaFiscal.desdeJson(_json(r));
  }

  /// `GET /fiscalizacion/resumen`.
  Future<ResumenFiscalizacion> resumenFiscalizacion() async =>
      ResumenFiscalizacion.desdeJson(
        _json(await _enviar('GET', '/fiscalizacion/resumen')),
      );

  /// `GET /fiscalizacion/verificaciones`.
  Future<Pagina<Verificacion>> listarVerificaciones({
    int limite = 20,
    String? cursor,
  }) async {
    final Response<dynamic> r = await _enviar(
      'GET',
      '/fiscalizacion/verificaciones',
      consulta: <String, dynamic>{'limite': limite, 'cursor': ?cursor},
    );
    return Pagina.desdeJson(_json(r), Verificacion.desdeJson);
  }

  /// `GET /fiscalizacion/infracciones`.
  Future<Pagina<Infraccion>> listarInfracciones({
    int limite = 20,
    String? cursor,
  }) async {
    final Response<dynamic> r = await _enviar(
      'GET',
      '/fiscalizacion/infracciones',
      consulta: <String, dynamic>{'limite': limite, 'cursor': ?cursor},
    );
    return Pagina.desdeJson(_json(r), Infraccion.desdeJson);
  }

  /// `POST /fiscalizacion/infracciones`: emite la boleta (Reglamento SIMERT,
  /// Art. 14). Con `EXCESO_TIEMPO` va la sesión; con `SIN_REGISTRO`, la placa.
  /// El monto lo calcula el servidor.
  Future<Infraccion> registrarInfraccion({
    String? sesionId,
    String? placa,
    MotivoInfraccion motivo = MotivoInfraccion.excesoTiempo,
    String? observacion,
  }) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/fiscalizacion/infracciones',
      cuerpo: <String, dynamic>{
        'motivo': motivo.codigo,
        'sesion_id': ?sesionId,
        'placa': ?placa,
        if (observacion != null && observacion.isNotEmpty)
          'observacion': observacion,
      },
    );
    return Infraccion.desdeJson(_json(r));
  }

  /// `POST /fiscalizacion/infracciones/{infraccion_id}/evidencia`
  /// (multipart, JPEG o PNG, máximo 5 MB, una foto por `tipo`).
  Future<Infraccion> adjuntarEvidencia({
    required String infraccionId,
    required Uint8List bytes,
    required String nombreArchivo,
    TipoEvidencia tipo = TipoEvidencia.incumplimiento,
  }) async {
    final bool esPng = nombreArchivo.toLowerCase().endsWith('.png');
    final Response<dynamic> r = await _enviar(
      'POST',
      '/fiscalizacion/infracciones/$infraccionId/evidencia',
      cuerpo: FormData.fromMap(<String, dynamic>{
        'tipo': tipo.codigo,
        'foto': MultipartFile.fromBytes(
          bytes,
          filename: nombreArchivo,
          contentType: DioMediaType('image', esPng ? 'png' : 'jpeg'),
        ),
      }),
    );
    return Infraccion.desdeJson(_json(r));
  }

  // --------------------------------------------------------- Infracciones

  /// `GET /infracciones?placa=`: notificaciones de una placa (Art. 11).
  Future<Pagina<Infraccion>> infraccionesPorPlaca(
    String placa, {
    int limite = 20,
    String? cursor,
  }) async {
    final Response<dynamic> r = await _enviar(
      'GET',
      '/infracciones',
      consulta: <String, dynamic>{
        'placa': placa,
        'limite': limite,
        'cursor': ?cursor,
      },
    );
    return Pagina.desdeJson(_json(r), Infraccion.desdeJson);
  }

  /// `POST /infracciones/{infraccion_id}/pago` con `Idempotency-Key`
  /// (pago voluntario con el saldo, Art. 16).
  Future<Infraccion> pagarInfraccion(
    String infraccionId, {
    required String claveIdempotencia,
  }) async {
    final Response<dynamic> r = await _enviar(
      'POST',
      '/infracciones/$infraccionId/pago',
      cabeceras: <String, String>{'Idempotency-Key': claveIdempotencia},
    );
    return Infraccion.desdeJson(_json(r));
  }

  // ------------------------------------------------------------ Catálogo

  /// `GET /zonas`.
  Future<List<Zona>> listarZonas() async {
    final Response<dynamic> r = await _enviar(
      'GET',
      '/zonas',
      autenticada: false,
    );
    return leerLista(_json(r)['items'], Zona.desdeJson);
  }

  /// `GET /zonas/{zona_codigo}/tramos`.
  Future<List<Tramo>> listarTramos(String zonaCodigo) async {
    final Response<dynamic> r = await _enviar(
      'GET',
      '/zonas/$zonaCodigo/tramos',
      autenticada: false,
    );
    return leerLista(_json(r)['items'], Tramo.desdeJson);
  }
}
