import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simert_movil/estado/proveedores.dart';
import 'package:simert_movil/main.dart';
import 'package:simert_movil/servicios/almacen_sesion.dart';
import 'package:simert_movil/servicios/lector_nfc.dart';
import 'package:simert_movil/servicios/selector_foto.dart';
import 'package:simert_movil/servicios/ubicacion.dart';

import 'api_falsa.dart';
import 'datos_prueba.dart';

class LectorNfcFalso implements LectorNfc {
  LectorNfcFalso([this.lectura]);

  LecturaSticker? lectura;
  int lecturas = 0;

  @override
  Future<LecturaSticker> leerSticker({Duration limite = Duration.zero}) async {
    lecturas++;
    final LecturaSticker? valor = lectura;
    if (valor == null) {
      throw const ErrorNfc('No se detectó ningún sticker.');
    }
    return valor;
  }

  @override
  Future<void> cancelar() async {}
}

class UbicacionFalsa implements ServicioUbicacion {
  UbicacionFalsa([
    this.posicion = const PosicionGps(
      latitud: -3.995012,
      longitud: -79.204318,
      precisionM: 6,
    ),
  ]);

  PosicionGps posicion;

  @override
  Future<PosicionGps> posicionActual() async => posicion;
}

class SelectorFotoFalso implements SelectorFoto {
  @override
  Future<FotoEvidencia?> tomarFoto() async => FotoEvidencia(
    bytes: Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF]),
    nombreArchivo: 'evidencia.jpg',
  );
}

/// Rutas mínimas para un conductor con sesión guardada.
Map<String, Manejador> rutasConductor() => <String, Manejador>{
  'POST /auth/refresh': responder(sesionAuthJson()),
  'GET /vehiculos': responder(<String, dynamic>{
    'items': <Map<String, dynamic>>[vehiculoJson()],
  }),
  'GET /billetera': responder(billeteraJson()),
  'GET /parqueos/activo': responder(<String, dynamic>{'sesion': null}),
  'GET /zonas': responder(<String, dynamic>{'items': zonasJson}),
  'GET /zonas/A/tramos': responder(<String, dynamic>{
    'items': <Map<String, dynamic>>[tramoJson],
  }),
  'GET /zonas/B/tramos': responder(<String, dynamic>{
    'items': <Map<String, dynamic>>[],
  }),
};

/// Rutas mínimas para un controlador con sesión guardada.
Map<String, Manejador> rutasControlador() => <String, Manejador>{
  'POST /auth/refresh': responder(sesionAuthJson(rol: 'CONTROLADOR')),
  'GET /fiscalizacion/resumen': responder(resumenJson),
  'GET /fiscalizacion/verificaciones': responder(verificacionesJson),
  'GET /fiscalizacion/infracciones': responder(<String, dynamic>{
    'items': <Map<String, dynamic>>[],
  }),
};

/// Monta la app completa contra la API falsa.
Future<ApiFalsa> montarApp(
  WidgetTester tester, {
  required Map<String, Manejador> rutas,
  bool conSesionGuardada = true,
  LectorNfc? lector,
  ServicioUbicacion? ubicacion,
  Size tamano = const Size(400, 900),
  double escala = 1,
  List<Locale> idiomas = const <Locale>[Locale('es', 'EC')],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = tamano;
  tester.platformDispatcher.textScaleFactorTestValue = escala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // La app ya no fija el idioma: sigue al teléfono. Las pruebas simulan un
  // teléfono en español de Ecuador salvo que pidan otro idioma.
  tester.platformDispatcher.localesTestValue = idiomas;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);

  final ApiFalsa api = ApiFalsa(rutas);
  final AlmacenSesionMemoria almacen = AlmacenSesionMemoria();
  if (conSesionGuardada) {
    await almacen.guardarRefreshToken('refresco-0');
  }
  await tester.pumpWidget(
    ProviderScope(
      retry: (intento, error) => null,
      overrides: [
        dioProvider.overrideWithValue(api.crearDio()),
        almacenSesionProvider.overrideWithValue(almacen),
        lectorNfcProvider.overrideWithValue(lector ?? LectorNfcFalso()),
        ubicacionProvider.overrideWithValue(ubicacion ?? UbicacionFalsa()),
        selectorFotoProvider.overrideWithValue(SelectorFotoFalso()),
      ],
      child: const SimertApp(),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}
