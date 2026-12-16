import 'estado_simert.dart';
import 'json.dart';

/// `SesionParqueo.estado`.
enum EstadoSesion {
  activa('ACTIVA'),
  finalizada('FINALIZADA'),
  expirada('EXPIRADA');

  const EstadoSesion(this.codigo);

  final String codigo;

  static EstadoSesion desdeCodigo(String codigo) =>
      EstadoSesion.values.firstWhere((e) => e.codigo == codigo);
}

/// Espejo de `components.schemas.SesionParqueo`.
///
/// `vence_en`, `estado_fiscal` y los minutos los calcula el servidor. La app
/// solo usa el reloj local para animar la cuenta regresiva hacia `venceEn`.
class SesionParqueo {
  const SesionParqueo({
    required this.id,
    required this.vehiculoId,
    required this.placa,
    required this.tramoId,
    required this.tramoNombre,
    required this.zonaCodigo,
    required this.estado,
    required this.estadoFiscal,
    required this.inicioEn,
    required this.venceEn,
    required this.minutosTranscurridos,
    required this.minutosRestantes,
    required this.tarifaBloqueCentavos,
    required this.bloqueMinutos,
    required this.maximoMinutos,
    required this.montoReservadoCentavos,
    this.finEn,
    this.montoCobradoCentavos,
    this.reembolsoCentavos,
    this.tarifaHoraCentavos,
    this.exoneracion = 'NINGUNA',
  });

  factory SesionParqueo.desdeJson(Json json) {
    return SesionParqueo(
      id: json['id'] as String,
      vehiculoId: json['vehiculo_id'] as String,
      placa: json['placa'] as String,
      tramoId: json['tramo_id'] as String,
      tramoNombre: json['tramo_nombre'] as String,
      zonaCodigo: json['zona_codigo'] as String,
      estado: EstadoSesion.desdeCodigo(json['estado'] as String),
      estadoFiscal: EstadoSimert.desdeCodigo(json['estado_fiscal'] as String),
      inicioEn: leerFecha(json['inicio_en']),
      venceEn: leerFecha(json['vence_en']),
      finEn: leerFechaOpcional(json['fin_en']),
      minutosTranscurridos: leerEntero(json['minutos_transcurridos']),
      minutosRestantes: leerEntero(json['minutos_restantes']),
      tarifaBloqueCentavos: leerEntero(json['tarifa_bloque_centavos']),
      bloqueMinutos: leerEntero(json['bloque_minutos']),
      maximoMinutos: leerEntero(json['maximo_minutos']),
      montoReservadoCentavos: leerEntero(json['monto_reservado_centavos']),
      montoCobradoCentavos: leerEnteroOpcional(json['monto_cobrado_centavos']),
      reembolsoCentavos: leerEnteroOpcional(json['reembolso_centavos']),
      tarifaHoraCentavos: leerEnteroOpcional(json['tarifa_hora_centavos']),
      exoneracion: json['exoneracion'] as String? ?? 'NINGUNA',
    );
  }

  final String id;
  final String vehiculoId;
  final String placa;
  final String tramoId;
  final String tramoNombre;
  final String zonaCodigo;
  final EstadoSesion estado;
  final EstadoSimert estadoFiscal;
  final DateTime inicioEn;
  final DateTime venceEn;
  final DateTime? finEn;
  final int minutosTranscurridos;
  final int minutosRestantes;
  final int tarifaBloqueCentavos;
  final int bloqueMinutos;
  final int maximoMinutos;
  final int montoReservadoCentavos;
  final int? montoCobradoCentavos;
  final int? reembolsoCentavos;

  /// Base del cobro por fracciones (Reglamento SIMERT, Art. 12).
  final int? tarifaHoraCentavos;

  /// `NINGUNA`, `DISCAPACIDAD` o `ELECTRICO` (sesión sin costo).
  final String exoneracion;

  bool get exonerada => exoneracion != 'NINGUNA';

  bool get activa => estado == EstadoSesion.activa;
}

/// Cuerpo de `POST /parqueos` (`SesionCrear`). No lleva duración: el
/// servidor reserva el máximo continuo de la zona.
class SesionCrear {
  const SesionCrear({
    required this.vehiculoId,
    required this.latitud,
    required this.longitud,
    this.precisionM,
  });

  final String vehiculoId;
  final double latitud;
  final double longitud;
  final double? precisionM;

  Json aJson() => <String, dynamic>{
    'vehiculo_id': vehiculoId,
    'latitud': latitud,
    'longitud': longitud,
    'precision_m': ?precisionM,
  };
}
