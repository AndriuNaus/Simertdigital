import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../../servicios/lector_nfc.dart';
import '../../servicios/selector_foto.dart';
import '../../servicios/ubicacion.dart';
import 'servidor_demo.dart';

/// Lector NFC simulado: tarda lo mismo que una lectura real (~1,2 s) y
/// entrega el sticker que corresponde según el rol (ver
/// [ServidorDemo.siguienteSticker]).
class LectorNfcDemo implements LectorNfc {
  LectorNfcDemo(this._servidor);

  final ServidorDemo _servidor;
  bool _cancelado = false;

  @override
  Future<LecturaSticker> leerSticker({
    Duration limite = const Duration(seconds: 30),
  }) async {
    _cancelado = false;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (_cancelado) {
      throw const ErrorNfc('Lectura cancelada.');
    }
    return _servidor.siguienteSticker();
  }

  @override
  Future<void> cancelar() async {
    _cancelado = true;
  }
}

/// Escenarios de ubicación que se pueden elegir en el modo demo.
enum EscenarioUbicacion {
  dentro('Dentro de zona'),
  fuera('Fuera de zona'),
  impreciso('GPS impreciso');

  const EscenarioUbicacion(this.etiqueta);

  final String etiqueta;
}

/// GPS simulado sobre los tramos del servidor demo (centro de Loja).
class UbicacionDemo implements ServicioUbicacion {
  /// Escenario actual; la pantalla "Iniciar parqueo" lo cambia.
  final ValueNotifier<EscenarioUbicacion> escenario =
      ValueNotifier<EscenarioUbicacion>(EscenarioUbicacion.dentro);

  @override
  Future<PosicionGps> posicionActual() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return switch (escenario.value) {
      // Calle Bolívar entre 10 de Agosto y Rocafuerte.
      EscenarioUbicacion.dentro => const PosicionGps(
        latitud: -3.99735,
        longitud: -79.20210,
        precisionM: 6,
      ),
      // A ~85 m al oeste del tramo más cercano.
      EscenarioUbicacion.fuera => const PosicionGps(
        latitud: -3.99735,
        longitud: -79.20302,
        precisionM: 5,
      ),
      EscenarioUbicacion.impreciso => const PosicionGps(
        latitud: -3.99735,
        longitud: -79.20210,
        precisionM: 28,
      ),
    };
  }
}

/// Cámara simulada: entrega una imagen PNG mínima como evidencia.
class SelectorFotoDemo implements SelectorFoto {
  static final Uint8List _png = Uint8List.fromList(<int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
    0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99,
    0x3D, 0x1D, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
    0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  @override
  Future<FotoEvidencia?> tomarFoto() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return FotoEvidencia(bytes: _png, nombreArchivo: 'evidencia_demo.png');
  }
}
