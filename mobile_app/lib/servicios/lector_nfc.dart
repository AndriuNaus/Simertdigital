import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nfc_manager/ndef_record.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_manager/nfc_manager_ios.dart';
import 'package:nfc_manager_ndef/nfc_manager_ndef.dart';

/// Lo que entrega una lectura del sticker del parabrisas: el UID del chip y
/// el código impreso `LJ-XXXX-XXXX` grabado en su registro NDEF.
class LecturaSticker {
  const LecturaSticker({required this.uid, this.codigoImpreso});

  final String uid;

  /// `null` si el sticker no trae el NDEF esperado.
  final String? codigoImpreso;
}

/// Error de lectura NFC con un mensaje listo para el usuario.
class ErrorNfc implements Exception {
  const ErrorNfc(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Puerto de lectura NFC. Se usa solo en dos momentos (AGENTS.md §2.1):
/// el conductor al vincular su vehículo (RF-01) y el controlador al
/// fiscalizar (RF-04). Nunca para iniciar o finalizar un parqueo.
abstract interface class LectorNfc {
  Future<LecturaSticker> leerSticker({Duration limite});

  Future<void> cancelar();
}

final RegExp _patronCodigoImpreso = RegExp(r'LJ-[A-Z0-9]{4}-[A-Z0-9]{4}');

/// Extrae el `codigo_impreso` de los registros NDEF (texto o URI).
@visibleForTesting
String? codigoImpresoDesdeNdef(NdefMessage? mensaje) {
  if (mensaje == null) {
    return null;
  }
  for (final NdefRecord registro in mensaje.records) {
    final String texto = utf8.decode(registro.payload, allowMalformed: true);
    final Match? coincidencia = _patronCodigoImpreso.firstMatch(
      texto.toUpperCase(),
    );
    if (coincidencia != null) {
      return coincidencia.group(0);
    }
  }
  return null;
}

/// `04:A2:7B:9C:11:60:80` a partir de los bytes del identificador.
@visibleForTesting
String uidHex(Uint8List bytes) => bytes
    .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(':');

/// Implementación con `nfc_manager` (Android 10+ / iOS 13+).
class LectorNfcNativo implements LectorNfc {
  @override
  Future<LecturaSticker> leerSticker({
    Duration limite = const Duration(seconds: 30),
  }) async {
    final NfcAvailability disponibilidad;
    try {
      disponibilidad = await NfcManager.instance.checkAvailability();
    } on Object {
      // Web, escritorio o emulador sin el plugin nativo.
      throw const ErrorNfc('NFC no disponible en este dispositivo.');
    }
    if (disponibilidad == NfcAvailability.unsupported) {
      throw const ErrorNfc('Este teléfono no tiene NFC.');
    }
    if (disponibilidad == NfcAvailability.disabled) {
      throw const ErrorNfc('Activa el NFC en los ajustes del teléfono.');
    }

    final Completer<LecturaSticker> resultado = Completer<LecturaSticker>();
    await NfcManager.instance.startSession(
      pollingOptions: <NfcPollingOption>{
        NfcPollingOption.iso14443,
        NfcPollingOption.iso15693,
      },
      alertMessageIos: 'Acerca el teléfono al sticker del parabrisas.',
      onDiscovered: (NfcTag tag) async {
        try {
          final Uint8List? id = _identificador(tag);
          if (id == null || id.isEmpty) {
            throw const ErrorNfc('No se pudo leer el identificador.');
          }
          final Ndef? ndef = Ndef.from(tag);
          final NdefMessage? mensaje =
              ndef?.cachedMessage ?? await ndef?.read();
          if (!resultado.isCompleted) {
            resultado.complete(
              LecturaSticker(
                uid: uidHex(id),
                codigoImpreso: codigoImpresoDesdeNdef(mensaje),
              ),
            );
          }
        } on Object catch (error) {
          if (!resultado.isCompleted) {
            resultado.completeError(
              error is ErrorNfc
                  ? error
                  : const ErrorNfc('Lectura interrumpida. Inténtalo de nuevo.'),
            );
          }
        } finally {
          await NfcManager.instance.stopSession();
        }
      },
    );

    return resultado.future.timeout(
      limite,
      onTimeout: () async {
        await cancelar();
        throw const ErrorNfc('No se detectó ningún sticker.');
      },
    );
  }

  Uint8List? _identificador(NfcTag tag) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return NfcTagAndroid.from(tag)?.id;
    }
    return MiFareIos.from(tag)?.identifier ??
        Iso7816Ios.from(tag)?.identifier ??
        Iso15693Ios.from(tag)?.identifier;
  }

  @override
  Future<void> cancelar() => NfcManager.instance.stopSession();
}
