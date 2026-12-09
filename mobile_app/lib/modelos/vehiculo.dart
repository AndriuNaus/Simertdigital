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
  });

  factory Vehiculo.desdeJson(Json json) {
    final Json? nfc = leerObjetoOpcional(json['nfc']);
    return Vehiculo(
      id: json['id'] as String,
      placa: json['placa'] as String,
      marca: json['marca'] as String,
      modelo: json['modelo'] as String,
      anio: leerEnteroOpcional(json['anio']),
      color: json['color'] as String?,
      nfc: nfc == null ? null : NfcVinculo.desdeJson(nfc),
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
