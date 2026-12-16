import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simert_movil/servicios/lector_nfc.dart';
import 'package:simert_movil/servicios/ubicacion.dart';

import 'apoyo/api_falsa.dart';
import 'apoyo/app_prueba.dart';
import 'apoyo/datos_prueba.dart';

Future<void> _irAPestana(WidgetTester tester, String etiqueta) async {
  final Finder barra = find.byType(NavigationBar);
  await tester.tap(
    find.descendant(
      of: barra.evaluate().isEmpty ? find.byType(NavigationRail) : barra,
      matching: find.text(etiqueta),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login de conductor muestra su inicio con datos de la API', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      conSesionGuardada: false,
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'POST /auth/login': responder(sesionAuthJson()),
      },
    );

    expect(find.text('Ingresar'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('campo-identificacion')),
      '1104567890',
    );
    await tester.enterText(
      find.byKey(const Key('campo-contrasena')),
      'Loja2026*',
    );
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(api.de('POST /auth/login').single.json, <String, dynamic>{
      'identificacion': '1104567890',
      'contrasena': 'Loja2026*',
    });
    expect(find.text('Hola, María'), findsOneWidget);
    expect(find.text(r'$4.60'), findsOneWidget);
    expect(find.text('PBX-1234'), findsOneWidget);
    expect(
      api.de('GET /billetera').single.cabeceras['Authorization'],
      'Bearer acceso-1',
    );
  });

  testWidgets('credenciales inválidas muestran el mensaje del servidor', (
    tester,
  ) async {
    await montarApp(
      tester,
      conSesionGuardada: false,
      rutas: <String, Manejador>{
        'POST /auth/login': (_) => RespuestaFalsa.error(
          401,
          'NO_AUTENTICADO',
          'Cédula o contraseña incorrectas.',
        ),
      },
    );
    await tester.enterText(
      find.byKey(const Key('campo-identificacion')),
      '1104567890',
    );
    await tester.enterText(
      find.byKey(const Key('campo-contrasena')),
      '12345678',
    );
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.text('Cédula o contraseña incorrectas.'), findsOneWidget);
  });

  testWidgets('iniciar parqueo usa GPS (sin NFC) e Idempotency-Key', (
    tester,
  ) async {
    final LectorNfcFalso lector = LectorNfcFalso();
    final ApiFalsa api = await montarApp(
      tester,
      lector: lector,
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'POST /parqueos': (p) {
          return RespuestaFalsa(201, sesionParqueoJson());
        },
      },
    );

    await tester.tap(find.byKey(const Key('boton-iniciar-parqueo')));
    await tester.pumpAndSettle();
    expect(find.text('Ubicación lista'), findsOneWidget);
    expect(find.text('Zona A · Centro Histórico'), findsOneWidget);

    await tester.tap(find.byKey(const Key('boton-continuar-parqueo')));
    await tester.pumpAndSettle();
    expect(find.text(r'Confirmar y reservar $1.00'), findsOneWidget);

    // Tras el inicio la API ya devuelve la sesión activa.
    api.rutas['GET /parqueos/activo'] = responder(<String, dynamic>{
      'sesion': sesionParqueoJson(),
    });
    await tester.tap(find.byKey(const Key('boton-confirmar-parqueo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    final PeticionRegistrada peticion = api.de('POST /parqueos').single;
    expect(peticion.cabeceras['Idempotency-Key'], isA<String>());
    expect(peticion.json['vehiculo_id'], idVehiculo);
    expect(peticion.json['precision_m'], 6);
    expect(lector.lecturas, 0, reason: 'El conductor no reescanea el NFC.');
    expect(find.byKey(const Key('cuenta-regresiva')), findsOneWidget);
    expect(find.text('Extender tiempo'), findsNothing);
  });

  testWidgets('fuera de geocerca muestra el motivo y que no hubo cobro', (
    tester,
  ) async {
    await montarApp(
      tester,
      ubicacion: UbicacionFalsa(
        const PosicionGps(latitud: -3.99, longitud: -79.2, precisionM: 5),
      ),
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'POST /parqueos': (_) => RespuestaFalsa.error(
          422,
          'FUERA_DE_GEOCERCA',
          'El vehículo está a 85 m del tramo más cercano (máximo 15 m).',
          detalle: <String, dynamic>{'distancia_m': 85},
        ),
      },
    );

    await tester.tap(find.byKey(const Key('boton-iniciar-parqueo')));
    await tester.pumpAndSettle();
    expect(find.text('No pareces estar en un tramo SIMERT'), findsOneWidget);
    await tester.tap(find.byKey(const Key('boton-continuar-parqueo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('boton-confirmar-parqueo')));
    await tester.pumpAndSettle();

    expect(find.text('Estás fuera de la zona SIMERT'), findsOneWidget);
    expect(
      find.text('No se realizó ningún cobro y tu saldo se conserva.'),
      findsOneWidget,
    );
    expect(find.text('a 85 m (máx. 15 m)'), findsOneWidget);
    expect(find.text('Volver a intentar'), findsOneWidget);
  });

  testWidgets('GPS impreciso bloquea el inicio antes de llamar a la API', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      ubicacion: UbicacionFalsa(
        const PosicionGps(
          latitud: -3.995012,
          longitud: -79.204318,
          precisionM: 28,
        ),
      ),
      rutas: rutasConductor(),
    );
    await tester.tap(find.byKey(const Key('boton-iniciar-parqueo')));
    await tester.pumpAndSettle();

    expect(find.text('GPS impreciso'), findsOneWidget);
    final FilledButton continuar = tester.widget<FilledButton>(
      find.byKey(const Key('boton-continuar-parqueo')),
    );
    expect(continuar.onPressed, isNull);
    expect(api.de('POST /parqueos'), isEmpty);
  });

  testWidgets('finalizar parqueo liquida con Idempotency-Key', (tester) async {
    final ApiFalsa api = await montarApp(
      tester,
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'GET /parqueos/activo': responder(<String, dynamic>{
          'sesion': sesionParqueoJson(),
        }),
        'POST /parqueos/$idSesion/finalizar': responder(<String, dynamic>{
          ...sesionParqueoJson(),
          'estado': 'FINALIZADA',
          'minutos_transcurridos': 50,
          'monto_cobrado_centavos': 50,
          'reembolso_centavos': 50,
        }),
      },
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Parqueo'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('boton-finalizar-parqueo')));
    await tester.pump(const Duration(milliseconds: 500));
    api.rutas['GET /parqueos/activo'] = responder(<String, dynamic>{
      'sesion': null,
    });
    await tester.tap(find.text('Finalizar').last);
    await tester.pumpAndSettle();

    expect(
      api
          .de('POST /parqueos/$idSesion/finalizar')
          .single
          .cabeceras['Idempotency-Key'],
      isA<String>(),
    );
    expect(find.textContaining(r'Cobrado: $0.50'), findsOneWidget);
    expect(find.textContaining(r'Reembolsado: $0.50'), findsOneWidget);
  });

  testWidgets('Multas lista las boletas por placa y paga con el saldo', (
    tester,
  ) async {
    final ApiFalsa api = await montarApp(
      tester,
      tamano: const Size(400, 1400),
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'GET /infracciones': responder(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            infraccionJson(
              fotos: <String>['INCUMPLIMIENTO', 'VEHICULO', 'BOLETA_FIJADA'],
            ),
            infraccionJson(
              id: 'ee000000-0000-4000-8000-0000000000ff',
              numero: 98,
              motivo: 'SIN_REGISTRO',
              estado: 'PAGADA',
              monto: 300,
            ),
          ],
          'siguiente_cursor': null,
        }),
        'POST /infracciones/$idInfraccion/pago': responder(
          infraccionJson(estado: 'PAGADA'),
        ),
      },
    );
    await _irAPestana(tester, 'Multas');

    expect(api.de('GET /infracciones').single.consulta, <String, String>{
      'placa': 'PBX-1234',
      'limite': '20',
    });
    expect(find.textContaining('B-000123 · PBX-1234'), findsOneWidget);
    expect(find.textContaining('B-000098 · PBX-1234'), findsOneWidget);
    expect(find.text('Fotos de evidencia: 3 de 3'), findsOneWidget);
    // Solo la boleta REGISTRADA dentro de plazo se puede pagar.
    expect(find.byKey(const Key('boton-pagar-$idInfraccion')), findsOneWidget);
    expect(
      find.byKey(const Key('boton-pagar-ee000000-0000-4000-8000-0000000000ff')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('boton-pagar-$idInfraccion')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmar-pago-multa')));
    await tester.pumpAndSettle();

    expect(
      api
          .de('POST /infracciones/$idInfraccion/pago')
          .single
          .cabeceras['Idempotency-Key'],
      isA<String>(),
    );
    expect(find.text('Boleta B-000123 pagada.'), findsOneWidget);
    // El saldo y las boletas se vuelven a pedir.
    expect(api.de('GET /infracciones'), hasLength(2));
  });

  testWidgets('Mis vehículos muestra el salvoconducto vigente', (tester) async {
    await montarApp(
      tester,
      tamano: const Size(400, 1600),
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'GET /vehiculos': responder(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            vehiculoJson(exoneracion: exoneracionDiscapacidadJson),
          ],
        }),
      },
    );
    await _irAPestana(tester, 'Vehículos');
    expect(
      find.text('Salvoconducto por discapacidad: parqueo sin costo (máx. 2 h)'),
      findsOneWidget,
    );
  });

  testWidgets('la orden de recarga muestra el código SIM generado por el '
      'servidor', (tester) async {
    final ApiFalsa api = await montarApp(
      tester,
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'POST /billetera/recargas': responder(<String, dynamic>{
          'id': 'ff000000-0000-4000-8000-00000000000f',
          'codigo': 'SIM-4F7K',
          'monto_centavos': 1000,
          'estado': 'PENDIENTE',
          'expira_en': '2099-12-04T14:05:00Z',
          'creada_en': '2099-12-03T14:05:00Z',
          'pagada_en': null,
        }, estado: 201),
      },
    );
    await _irAPestana(tester, 'Saldo');
    await tester.tap(find.text(r'$10.00'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('boton-generar-orden')));
    await tester.pumpAndSettle();

    expect(api.de('POST /billetera/recargas').single.json, <String, dynamic>{
      'monto_centavos': 1000,
    });
    expect(find.text('SIM-4F7K'), findsOneWidget);
    expect(find.text('Recarga de saldo'), findsOneWidget);
  });

  testWidgets('vincular vehículo: registra placa y lee el sticker una vez', (
    tester,
  ) async {
    const String idNuevo = '22222222-0000-4000-8000-000000000002';
    final ApiFalsa api = await montarApp(
      tester,
      lector: LectorNfcFalso(
        const LecturaSticker(
          uid: '04:11:22:33:44:55:66',
          codigoImpreso: 'LJ-AB12-CD34',
        ),
      ),
      rutas: <String, Manejador>{
        ...rutasConductor(),
        'POST /vehiculos': responder(
          vehiculoJson(id: idNuevo, placa: 'LBC-1234', conNfc: false),
          estado: 201,
        ),
        'POST /vehiculos/$idNuevo/nfc': responder(<String, dynamic>{
          ...nfcJson(),
          'vehiculo_id': idNuevo,
          'codigo_impreso': 'LJ-AB12-CD34',
        }, estado: 201),
      },
    );
    await _irAPestana(tester, 'Vehículos');
    await tester.tap(find.byTooltip('Registrar vehículo'));
    await tester.pumpAndSettle();

    expect(find.text('Paso 1 de 3 · Datos del vehículo'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('campo-placa')), 'lbc1234');
    await tester.enterText(find.byKey(const Key('campo-marca')), 'Chevrolet');
    await tester.enterText(find.byKey(const Key('campo-modelo')), 'Aveo');
    await tester.tap(find.byKey(const Key('boton-registrar-vehiculo')));
    await tester.pumpAndSettle();

    expect(api.de('POST /vehiculos').single.json['placa'], 'LBC-1234');
    expect(find.text('Paso 2 de 3 · Registra tu sticker'), findsOneWidget);
    expect(find.text('Ingresar el código impreso'), findsNothing);

    await tester.tap(find.byKey(const Key('boton-escanear-sticker')));
    await tester.pumpAndSettle();

    expect(
      api.de('POST /vehiculos/$idNuevo/nfc').single.json,
      <String, dynamic>{
        'uid': '04:11:22:33:44:55:66',
        'codigo_impreso': 'LJ-AB12-CD34',
      },
    );
    expect(find.text('¡Vehículo vinculado!'), findsOneWidget);
  });

  testWidgets('mis vehículos muestra el sticker y no ofrece revocar', (
    tester,
  ) async {
    await montarApp(tester, rutas: rutasConductor());
    await _irAPestana(tester, 'Vehículos');

    expect(find.textContaining('LJ-7F3K-92QD'), findsOneWidget);
    expect(find.text('Revocar sticker'), findsNothing);
    expect(find.textContaining('Dirección de Tránsito'), findsOneWidget);
  });

  testWidgets('navegación adaptable: barra en compacto y riel en ancho', (
    tester,
  ) async {
    await montarApp(tester, rutas: rutasConductor());
    expect(find.byType(NavigationBar), findsOneWidget);

    tester.view.physicalSize = const Size(1100, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Hola, María'), findsOneWidget);
  });

  for (final Size tamano in const <Size>[Size(360, 640), Size(720, 360)]) {
    testWidgets('inicio del conductor no desborda con textScaler 2.0 en '
        '${tamano.width.toInt()}x${tamano.height.toInt()}', (tester) async {
      await montarApp(
        tester,
        rutas: rutasConductor(),
        tamano: tamano,
        escala: 2,
      );
      expect(tester.takeException(), isNull);
      await _irAPestana(tester, 'Saldo');
      expect(tester.takeException(), isNull);
      await _irAPestana(tester, 'Vehículos');
      expect(tester.takeException(), isNull);
    });
  }
}
