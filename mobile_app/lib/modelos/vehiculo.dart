import 'estado_simert.dart';

/// Vehículo registrado por el conductor con su sticker NFC ya vinculado.
class VehiculoConductor {
  const VehiculoConductor({
    required this.placa,
    required this.marcaModelo,
    required this.color,
    required this.nfcUid,
    required this.tramo,
  });

  final String placa;
  final String marcaModelo;
  final String color;
  final String nfcUid;
  final String tramo;
}

/// Sesión de parqueo activa. El reloj del servidor es la fuente de verdad;
/// aquí se usa `DateTime` local solo para el prototipo de UI.
class SesionParqueo {
  const SesionParqueo({
    required this.inicio,
    required this.vence,
    required this.zona,
    required this.tarifaHora,
    required this.maximoMinutos,
  });

  final DateTime inicio;
  final DateTime vence;
  final String zona;
  final double tarifaHora;
  final int maximoMinutos;

  /// Minutos restantes (nunca negativos) calculados contra el reloj local.
  int minutosRestantes(DateTime ahora) {
    final diferencia = vence.difference(ahora).inMinutes;
    return diferencia < 0 ? 0 : diferencia;
  }
}

/// Fila de la vista de fiscalización del controlador (RF-04).
class VehiculoFiscalizado {
  const VehiculoFiscalizado({
    required this.placa,
    required this.propietario,
    required this.marcaModelo,
    required this.color,
    required this.nfcUid,
    required this.tramo,
    required this.zona,
    required this.estado,
    required this.permanencia,
    required this.deuda,
    required this.ultimaLectura,
  });

  final String placa;
  final String propietario;
  final String marcaModelo;
  final String color;
  final String nfcUid;
  final String tramo;
  final String zona;
  final EstadoSimert estado;
  final Duration permanencia;
  final double deuda;
  final DateTime ultimaLectura;
}
