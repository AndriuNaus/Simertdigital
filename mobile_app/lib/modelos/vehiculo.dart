import 'json.dart';

/// Estado del vínculo del sticker (`NfcVinculo.estado`).
enum EstadoNfc { activo, revocado }

/// Espejo de `components.schemas.NfcVinculo`.
class NfcVinculo {
  const NfcVinculo({
    required this.vehiculoId,
    required this.uid,
    required this.codigoImpreso,
    required this.estado,
    required this.vinculadoEn,
    this.revocadoEn,
    this.motivoRevocacion,
  });

  factory NfcVinculo.desdeJson(Json json) {
    return NfcVinculo(
      vehiculoId: json['vehiculo_id'] as String,
      uid: json['uid'] as String,
      codigoImpreso: json['codigo_impreso'] as String,
      estado: json['estado'] == 'ACTIVO'
          ? EstadoNfc.activo
          : EstadoNfc.revocado,
      vinculadoEn: leerFecha(json['vinculado_en']),
      revocadoEn: leerFechaOpcional(json['revocado_en']),
      motivoRevocacion: json['motivo_revocacion'] as String?,
    );
  }

  final String vehiculoId;
  final String uid;
  final String codigoImpreso;
  final EstadoNfc estado;
  final DateTime vinculadoEn;
  final DateTime? revocadoEn;
  final String? motivoRevocacion;

  bool get activo => estado == EstadoNfc.activo;
}

/// Espejo de `components.schemas.ExoneracionVehiculo` (Reglamento SIMERT,
/// Art. 8-9 y Disp. Gral. Quinta). Solo la asigna la administración.
class ExoneracionVehiculo {
  const ExoneracionVehiculo({
    required this.tipo,
    required this.vigente,
    this.salvoconductoCodigo,
    this.beneficiario,
    this.vigenteHasta,
  });

  factory ExoneracionVehiculo.desdeJson(Json json) {
    final String? hasta = json['vigente_hasta'] as String?;
    return ExoneracionVehiculo(
      tipo: json['tipo'] as String,
      vigente: json['vigente'] as bool,
      salvoconductoCodigo: json['salvoconducto_codigo'] as String?,
      beneficiario: json['beneficiario'] as String?,
      vigenteHasta: hasta == null ? null : DateTime.parse(hasta),
    );
  }

  /// `DISCAPACIDAD` o `ELECTRICO`.
  final String tipo;
  final bool vigente;
  final String? salvoconductoCodigo;
  final String? beneficiario;
  final DateTime? vigenteHasta;

  bool get esDiscapacidad => tipo == 'DISCAPACIDAD';

  /// "Salvoconducto por discapacidad" o "Vehículo eléctrico".
  String get etiqueta =>
      esDiscapacidad ? 'Salvoconducto por discapacidad' : 'Vehículo eléctrico';
}

/// Espejo de `components.schemas.Vehiculo`.
class Vehiculo {
  const Vehiculo({
    required this.id,
    required this.placa,
    required this.marca,
    required this.modelo,
    required this.creadoEn,
    this.anio,
    this.color,
    this.nfc,
    this.exoneracion,
  });

  factory Vehiculo.desdeJson(Json json) {
    final Json? nfc = leerObjetoOpcional(json['nfc']);
    final Json? exoneracion = leerObjetoOpcional(json['exoneracion']);
    return Vehiculo(
      id: json['id'] as String,
      placa: json['placa'] as String,
      marca: json['marca'] as String,
      modelo: json['modelo'] as String,
      anio: leerEnteroOpcional(json['anio']),
      color: json['color'] as String?,
      nfc: nfc == null ? null : NfcVinculo.desdeJson(nfc),
      exoneracion: exoneracion == null
          ? null
          : ExoneracionVehiculo.desdeJson(exoneracion),
      creadoEn: leerFecha(json['creado_en']),
    );
  }

  final String id;
  final String placa;
  final String marca;
  final String modelo;
  final int? anio;
  final String? color;
  final NfcVinculo? nfc;
  final ExoneracionVehiculo? exoneracion;
  final DateTime creadoEn;

  /// Solo un vehículo con sticker activo puede iniciar parqueo (RF-02).
  bool get tieneStickerActivo => nfc?.activo ?? false;

  /// "Chevrolet Aveo 2019 · Plateado".
  String get descripcion {
    final StringBuffer texto = StringBuffer('$marca $modelo');
    if (anio != null) {
      texto.write(' $anio');
    }
    if (color != null && color!.isNotEmpty) {
      texto.write(' · $color');
    }
    return texto.toString();
  }
}

/// Cuerpo de `POST /vehiculos` (`VehiculoCrear`).
class VehiculoCrear {
  const VehiculoCrear({
    required this.placa,
    required this.marca,
    required this.modelo,
    this.anio,
    this.color,
  });

  final String placa;
  final String marca;
  final String modelo;
  final int? anio;
  final String? color;

  Json aJson() => <String, dynamic>{
    'placa': placa,
    'marca': marca,
    'modelo': modelo,
    'anio': ?anio,
    if (color != null && color!.isNotEmpty) 'color': color,
  };
}
