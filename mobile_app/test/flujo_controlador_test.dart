import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simert_movil/servicios/lector_nfc.dart';

import 'apoyo/api_falsa.dart';
import 'apoyo/app_prueba.dart';
import 'apoyo/datos_prueba.dart';

/// Desplaza hasta el widget antes de tocarlo (letra al 200 %).
Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
}

void main() {
  testWidgets('inicio del controlador muestra turno y contadores', (
    tester,
  ) async {
    await montarApp(tester, rutas: rutasControlador());

    expect(find.text('Carlos Toledo'), findsOneWidget);
    expect(find.text('38'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.textContaining('Turno 14:00–18:00'), findsOneWidget);
    expect(find.text('LBC-1234'), findsOneWidget);
  });

  testWidgets('escanear el sticker consulta por nfc_uid y muestra ACTIVO', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      lector: LectorNfcFalso(
        const LecturaSticker(
          uid: '04:A2:7B:9C:11:60:80',
          codigoImpreso: 'LJ-7F3K-92QD',
        ),
      ),
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': responder(
          consultaFiscalJson(estado: 'ACTIVO', metodo: 'NFC'),
        ),
      },
    );
    await tester.tap(find.byKey(const Key('boton-verificar-nfc')));
    await tester.pumpAndSettle();

    expect(
      api.de('GET /fiscalizacion/consulta').single.consulta,
      <String, String>{'nfc_uid': '04:A2:7B:9C:11:60:80'},
    );
    expect(find.byKey(const Key('estado-fiscal')), findsOneWidget);
    expect(find.text('ACTIVO'), findsOneWidget);
    expect(find.textContaining('Sticker leído por NFC'), findsOneWidget);
    expect(find.byKey(const Key('boton-registrar-novedad')), findsNothing);
  });

  testWidgets('búsqueda por placa VENCIDO registra la novedad con foto', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      tamano: const Size(400, 1600),
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': responder(consultaFiscalJson()),
        'POST /fiscalizacion/infracciones': responder(
          infraccionJson(),
          estado: 201,
        ),
        'POST /fiscalizacion/infracciones/ee000000-0000-4000-8000-00000000000e/evidencia':
            responder(infraccionJson(evidencia: 'https://firmada/foto.jpg')),
      },
    );
    await tester.tap(find.byKey(const Key('boton-busqueda-manual')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Placa'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('campo-busqueda')), 'pbx1234');
    await tester.tap(find.byKey(const Key('boton-consultar')));
    await tester.pumpAndSettle();

    expect(
      api.de('GET /fiscalizacion/consulta').single.consulta,
      <String, String>{'placa': 'PBX-1234'},
    );
    expect(find.text('VENCIDO'), findsOneWidget);
    expect(
      find.textContaining(r'Sanción sugerida: $5.00 + cepo'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('campo-observacion')),
      'Vehículo frente al local 12-34.',
    );
    await tester.tap(find.text('Adjuntar foto de evidencia'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('boton-registrar-novedad')),
    );
    await tester.tap(find.byKey(const Key('boton-registrar-novedad')));
    await tester.pumpAndSettle();

    expect(
      api.de('POST /fiscalizacion/infracciones').single.json,
      <String, dynamic>{
        'sesion_id': idSesion,
        'observacion': 'Vehículo frente al local 12-34.',
      },
    );
    expect(
      api.peticiones.where((p) => p.ruta.endsWith('/evidencia')),
      hasLength(1),
    );
    expect(find.text('Con foto de evidencia'), findsOneWidget);
    expect(find.byKey(const Key('boton-verificar-siguiente')), findsOneWidget);
  });

  testWidgets('sin conexión la búsqueda queda pendiente y no muestra estado', (
    tester,
  ) async {
    await montarApp(
      tester,
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': (_) =>
            const RespuestaFalsa.sinConexion(),
      },
    );
    await tester.tap(find.byKey(const Key('boton-busqueda-manual')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('campo-busqueda')),
      'LJ-7F3K-92QD',
    );
    await tester.tap(find.byKey(const Key('boton-consultar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('verificacion-pendiente')), findsOneWidget);
    expect(find.text('Sin conexión con el servidor municipal'), findsOneWidget);
    expect(find.textContaining('No registres una novedad'), findsOneWidget);
  });

  testWidgets('resultado VENCIDO no desborda con textScaler 2.0', (
    tester,
  ) async {
    await montarApp(
      tester,
      tamano: const Size(360, 640),
      escala: 2,
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': responder(consultaFiscalJson()),
      },
    );
    expect(tester.takeException(), isNull);
    await _tocar(tester, find.byKey(const Key('boton-busqueda-manual')));
    await tester.pumpAndSettle();
    await _tocar(tester, find.text('Placa'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('campo-busqueda')), 'PBX-1234');
    await _tocar(tester, find.byKey(const Key('boton-consultar')));
    await tester.pumpAndSettle();
    expect(find.text('VENCIDO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
