import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simert_movil/main.dart';
import 'package:simert_movil/pantallas/pantalla_conductor.dart';
import 'package:simert_movil/pantallas/pantalla_controlador.dart';
import 'package:simert_movil/pantallas/pantalla_principal.dart';
import 'package:simert_movil/tema/notificador_tema.dart';
import 'package:simert_movil/tema/tema_app.dart';

/// Envuelve una pantalla con un tamaño y escala de texto controlados.
Widget _conTamano(
  Widget pantalla, {
  required Size tamano,
  double escala = 1,
  Brightness brillo = Brightness.light,
}) {
  return MaterialApp(
    theme: construirTema(brillo),
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(size: tamano, textScaler: TextScaler.linear(escala)),
        child: child!,
      );
    },
    home: pantalla,
  );
}

/// El tamaño de layout lo define la vista de prueba, no MediaQuery.
void _configurarVista(WidgetTester tester, Size tamano) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = tamano;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() {
    notificadorTema.value = ThemeMode.system;
  });

  tearDown(() {
    notificadorTema.value = ThemeMode.system;
  });

  testWidgets('compacto usa NavigationBar y expanded usa NavigationRail '
      'sin perder el estado de las pestañas', (tester) async {
    _configurarVista(tester, const Size(400, 900));

    await tester.pumpWidget(const SimertApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.verified_user_outlined),
      ),
    );
    await tester.pumpAndSettle();

    final Finder campo = find.byType(TextField);
    expect(campo, findsOneWidget);
    await tester.enterText(campo, 'PBX');
    await tester.pump();

    // Rotación / ventana ancha: cambia la navegación y el IndexedStack se
    // reparenta gracias al GlobalKey.
    tester.view.physicalSize = const Size(1000, 800);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    final TextField campoReconstruido = tester.widget<TextField>(
      find.byType(TextField),
    );
    expect(campoReconstruido.controller?.text, 'PBX');
  });

  testWidgets('el selector de la AppBar alterna Sistema, Claro y Oscuro', (
    tester,
  ) async {
    _configurarVista(tester, const Size(400, 900));

    await tester.pumpWidget(const SimertApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('Tema Oscuro'),
        matching: find.byType(CheckedPopupMenuItem<ThemeMode>),
      ),
    );
    await tester.pumpAndSettle();

    expect(notificadorTema.value, ThemeMode.dark);
    final BuildContext contexto = tester.element(find.byType(NavigationBar));
    expect(Theme.of(contexto).brightness, Brightness.dark);

    await tester.tap(find.byType(PopupMenuButton<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('Tema Claro'),
        matching: find.byType(CheckedPopupMenuItem<ThemeMode>),
      ),
    );
    await tester.pumpAndSettle();

    expect(notificadorTema.value, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.byType(NavigationBar))).brightness,
      Brightness.light,
    );
  });

  testWidgets('la tarjeta de sesión pasa de Column a Row en 480 dp', (
    tester,
  ) async {
    // 551 dp de ventana => 551 - 32 (pantalla) - 40 (tarjeta) = 479 dp.
    _configurarVista(tester, const Size(551, 1200));
    await tester.pumpWidget(
      _conTamano(
        const Scaffold(body: PantallaConductor()),
        tamano: const Size(551, 1200),
      ),
    );
    await tester.pumpAndSettle();

    final double yEstadoApilado = tester.getTopLeft(find.text('Estado')).dy;
    final double yTiempoApilado = tester
        .getTopLeft(find.text('Tiempo restante'))
        .dy;
    expect(yTiempoApilado, greaterThan(yEstadoApilado));

    // 553 dp de ventana => 481 dp disponibles: los bloques van en fila.
    tester.view.physicalSize = const Size(553, 1200);
    await tester.pumpWidget(
      _conTamano(
        const Scaffold(body: PantallaConductor()),
        tamano: const Size(553, 1200),
      ),
    );
    await tester.pumpAndSettle();

    final double yEstadoFila = tester.getTopLeft(find.text('Estado')).dy;
    final double yTiempoFila = tester
        .getTopLeft(find.text('Tiempo restante'))
        .dy;
    expect((yTiempoFila - yEstadoFila).abs(), lessThan(4));
  });

  testWidgets('el controlador conserva el vehículo seleccionado al girar', (
    tester,
  ) async {
    _configurarVista(tester, const Size(1100, 800));

    await tester.pumpWidget(
      MaterialApp(
        theme: temaClaro,
        home: const Scaffold(body: PantallaControlador()),
      ),
    );
    await tester.pumpAndSettle();

    // En expandido se muestra maestro-detalle.
    expect(find.text('LBA-5678'), findsOneWidget);
    await tester.tap(find.text('LBA-5678'));
    await tester.pumpAndSettle();
    expect(find.text('Luis Contento'), findsWidgets);

    // Al girar a compacto, la selección sigue viva en el State.
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();

    expect(find.text('Vehículo seleccionado'), findsOneWidget);
    expect(find.text('LBA-5678'), findsWidgets);
  });

  testWidgets('la búsqueda del controlador filtra por placa y por NFC', (
    tester,
  ) async {
    _configurarVista(tester, const Size(400, 900));
    await tester.pumpWidget(
      _conTamano(
        const Scaffold(body: PantallaControlador()),
        tamano: const Size(400, 900),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'PCD');
    await tester.pumpAndSettle();

    expect(find.text('PCD-9081'), findsOneWidget);
    expect(find.text('LBA-5678'), findsNothing);

    await tester.enterText(find.byType(TextField), '04:B1');
    await tester.pumpAndSettle();

    expect(find.text('LBA-5678'), findsOneWidget);
    expect(find.text('PCD-9081'), findsNothing);
  });

  testWidgets('en compacto el detalle del controlador se abre en hoja modal', (
    tester,
  ) async {
    _configurarVista(tester, const Size(400, 800));
    await tester.pumpWidget(
      MaterialApp(
        theme: temaClaro,
        home: const Scaffold(body: PantallaControlador()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('PCD-9081'));
    await tester.pumpAndSettle();

    expect(find.text('Datos del vehículo'), findsOneWidget);
    expect(find.text('Ana Toledo'), findsOneWidget);
  });

  for (final Brightness brillo in Brightness.values) {
    for (final ({String nombre, Widget pantalla}) caso
        in <({String nombre, Widget pantalla})>[
          (nombre: 'principal', pantalla: const PantallaPrincipal()),
          (
            nombre: 'conductor',
            pantalla: const Scaffold(body: PantallaConductor()),
          ),
          (
            nombre: 'controlador',
            pantalla: const Scaffold(body: PantallaControlador()),
          ),
        ]) {
      for (final ({String nombre, Size tamano}) formato
          in <({String nombre, Size tamano})>[
            (nombre: 'horizontal', tamano: const Size(720, 360)),
            (nombre: 'compacto', tamano: const Size(360, 640)),
            (nombre: 'tablet', tamano: const Size(900, 700)),
          ]) {
        testWidgets('${caso.nombre} no desborda con textScaler 2.0 en '
            '${formato.nombre} (${brillo.name})', (tester) async {
          _configurarVista(tester, formato.tamano);
          await tester.pumpWidget(
            _conTamano(
              caso.pantalla,
              tamano: formato.tamano,
              escala: 2,
              brillo: brillo,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
