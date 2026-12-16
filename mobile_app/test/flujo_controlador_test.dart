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

  testWidgets('búsqueda por placa VENCIDO emite la boleta con sus 3 fotos', (
    tester,
  ) async {
    final List<String> fotos = <String>[];
    final ApiFalsa api = await montarApp(
      tester,
      tamano: const Size(400, 2000),
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': responder(consultaFiscalJson()),
        'POST /fiscalizacion/infracciones': responder(
          infraccionJson(),
          estado: 201,
        ),
        'POST /fiscalizacion/infracciones/$idInfraccion/evidencia': (p) {
          fotos.add(p.json['tipo'] as String);
          return RespuestaFalsa(200, infraccionJson(fotos: fotos));
        },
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
    for (final String tipo in <String>[
      'INCUMPLIMIENTO',
      'VEHICULO',
      'BOLETA_FIJADA',
    ]) {
      await tester.ensureVisible(find.byKey(Key('boton-foto-$tipo')));
      await tester.tap(find.byKey(Key('boton-foto-$tipo')));
      await tester.pumpAndSettle();
    }
    expect(find.text('3 de 3 fotos'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const Key('boton-registrar-novedad')),
    );
    await tester.tap(find.byKey(const Key('boton-registrar-novedad')));
    await tester.pumpAndSettle();

    expect(
      api.de('POST /fiscalizacion/infracciones').single.json,
      <String, dynamic>{
        'motivo': 'EXCESO_TIEMPO',
        'sesion_id': idSesion,
        'observacion': 'Vehículo frente al local 12-34.',
      },
    );
    expect(fotos, <String>['INCUMPLIMIENTO', 'VEHICULO', 'BOLETA_FIJADA']);
    expect(find.textContaining('Boleta B-000123'), findsOneWidget);
    expect(find.text('Boleta completa con las 3 fotos'), findsOneWidget);
    expect(find.byKey(const Key('boton-verificar-siguiente')), findsOneWidget);
  });

  testWidgets('con una sola foto la boleta queda pendiente de completar', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      tamano: const Size(400, 2000),
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': responder(consultaFiscalJson()),
        'POST /fiscalizacion/infracciones': responder(
          infraccionJson(),
          estado: 201,
        ),
        'POST /fiscalizacion/infracciones/$idInfraccion/evidencia': responder(
          infraccionJson(fotos: <String>['INCUMPLIMIENTO']),
        ),
      },
    );
    await tester.tap(find.byKey(const Key('boton-busqueda-manual')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Placa'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('campo-busqueda')), 'PBX-1234');
    await tester.tap(find.byKey(const Key('boton-consultar')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('boton-foto-INCUMPLIMIENTO')),
    );
    await tester.tap(find.byKey(const Key('boton-foto-INCUMPLIMIENTO')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('boton-registrar-novedad')),
    );
    await tester.tap(find.byKey(const Key('boton-registrar-novedad')));
    await tester.pumpAndSettle();

    expect(
      api.peticiones.where((p) => p.ruta.endsWith('/evidencia')),
      hasLength(1),
    );
    expect(
      find.text('Faltan 2 fotos para completar la boleta'),
      findsOneWidget,
    );
    // Las fotos que faltan se pueden tomar después; la ya subida no.
    expect(
      tester
          .widget<InkWell>(
            find.descendant(
              of: find.byKey(const Key('boton-foto-INCUMPLIMIENTO')),
              matching: find.byType(InkWell),
            ),
          )
          .onTap,
      isNull,
    );
    expect(find.byKey(const Key('boton-foto-VEHICULO')), findsOneWidget);
  });

  testWidgets('SIN SESIÓN emite la boleta por no registro con la placa', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      tamano: const Size(400, 2000),
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': responder(
          consultaFiscalJson(estado: 'SIN_SESION'),
        ),
        'POST /fiscalizacion/infracciones': responder(
          infraccionJson(motivo: 'SIN_REGISTRO', monto: 300),
          estado: 201,
        ),
      },
    );
    await tester.tap(find.byKey(const Key('boton-busqueda-manual')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Placa'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('campo-busqueda')), 'PBX-1234');
    await tester.tap(find.byKey(const Key('boton-consultar')));
    await tester.pumpAndSettle();

    expect(find.text('Vehículo sin ocupación registrada'), findsOneWidget);
    expect(find.byKey(const Key('boton-registrar-novedad')), findsNothing);
    await tester.tap(find.byKey(const Key('boton-emitir-sin-registro')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('boton-registrar-novedad')),
    );
    await tester.tap(find.byKey(const Key('boton-registrar-novedad')));
    await tester.pumpAndSettle();

    expect(
      api.de('POST /fiscalizacion/infracciones').single.json,
      <String, dynamic>{'motivo': 'SIN_REGISTRO', 'placa': 'PBX-1234'},
    );
    expect(find.textContaining(r'$3.00'), findsWidgets);
  });

  testWidgets('SIN SESIÓN con salvoconducto vigente no ofrece boleta', (
    tester,
  ) async {
    final Map<String, dynamic> consulta = consultaFiscalJson(
      estado: 'SIN_SESION',
    )..['vehiculo'] = vehiculoJson(exoneracion: exoneracionDiscapacidadJson);
    await montarApp(
      tester,
      tamano: const Size(400, 1600),
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': responder(consulta),
      },
    );
    await tester.tap(find.byKey(const Key('boton-busqueda-manual')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Placa'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('campo-busqueda')), 'PBX-1234');
    await tester.tap(find.byKey(const Key('boton-consultar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('vehiculo-exonerado')), findsOneWidget);
    expect(find.textContaining('Jorge Ramírez'), findsOneWidget);
    expect(find.byKey(const Key('boton-emitir-sin-registro')), findsNothing);
  });

  testWidgets('placa que no está en SIMERT ofrece la boleta por no registro', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      tamano: const Size(400, 1800),
      rutas: <String, Manejador>{
        ...rutasControlador(),
        'GET /fiscalizacion/consulta': (_) => RespuestaFalsa.error(
          404,
          'NO_ENCONTRADO',
          'No hay un vehículo con esa placa.',
        ),
        'POST /fiscalizacion/infracciones': responder(
          infraccionJson(motivo: 'SIN_REGISTRO', monto: 300),
          estado: 201,
        ),
      },
    );
    await tester.tap(find.byKey(const Key('boton-busqueda-manual')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Placa'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('campo-busqueda')), 'LOA-0001');
    await tester.tap(find.byKey(const Key('boton-consultar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('placa-desconocida')), findsOneWidget);
    await tester.tap(find.byKey(const Key('boton-emitir-sin-registro')));
    await tester.pumpAndSettle();
    expect(find.text('Boleta por no registro'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const Key('boton-registrar-novedad')),
    );
    await tester.tap(find.byKey(const Key('boton-registrar-novedad')));
    await tester.pumpAndSettle();

    expect(
      api.de('POST /fiscalizacion/infracciones').single.json,
      <String, dynamic>{'motivo': 'SIN_REGISTRO', 'placa': 'LOA-0001'},
    );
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
