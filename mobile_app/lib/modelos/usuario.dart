import 'json.dart';

/// Roles del contrato (`components.schemas.Rol`).
enum Rol {
  conductor('CONDUCTOR'),
  controlador('CONTROLADOR'),
  admin('ADMIN'),
  servicio('SERVICIO');

  const Rol(this.codigo);

  final String codigo;

  static Rol desdeCodigo(String codigo) =>
      Rol.values.firstWhere((rol) => rol.codigo == codigo);
}

/// Espejo de `components.schemas.Usuario`.
class Usuario {
  const Usuario({
    required this.id,
    required this.identificacion,
    required this.nombres,
    required this.apellidos,
    required this.rol,
    required this.activo,
    required this.creadoEn,
    this.email,
  });

  factory Usuario.desdeJson(Json json) {
    return Usuario(
      id: json['id'] as String,
      identificacion: json['identificacion'] as String,
      nombres: json['nombres'] as String,
      apellidos: json['apellidos'] as String,
      email: json['email'] as String?,
      rol: Rol.desdeCodigo(json['rol'] as String),
      activo: json['activo'] as bool,
      creadoEn: leerFecha(json['creado_en']),
    );
  }

  final String id;
  final String identificacion;
  final String nombres;
  final String apellidos;
  final String? email;
  final Rol rol;
  final bool activo;
  final DateTime creadoEn;

  String get nombreCompleto => '$nombres $apellidos';

  /// Primer nombre para el saludo ("Hola, María").
  String get primerNombre => nombres.split(' ').first;
}

/// Espejo de `components.schemas.SesionAuth`.
class SesionAuth {
  const SesionAuth({
    required this.accessToken,
    required this.refreshToken,
    required this.expiraEn,
    required this.usuario,
  });

  factory SesionAuth.desdeJson(Json json) {
    return SesionAuth(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      expiraEn: leerFecha(json['expira_en']),
      usuario: Usuario.desdeJson(leerObjeto(json['usuario'])),
    );
  }

  final String accessToken;
  final String refreshToken;
  final DateTime expiraEn;
  final Usuario usuario;
}
