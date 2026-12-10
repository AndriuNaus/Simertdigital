import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simert_movil/l10n/app_localizations.dart';

import 'apoyo/app_prueba.dart';

/// GPE S7 — hallazgo H1: los textos salen del ARB y siguen el idioma del
/// teléfono, con el español como idioma principal.
void main() {
  test('el español es el primer idioma soportado', () {
    expect(AppLocalizations.supportedLocales.first, const Locale('es'));
  });

  test('los minutos usan plural ICU en español e inglés', () {
    final AppLocalizations es = lookupAppLocalizations(const Locale('es'));
    final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
    expect(es.verificacionQuedan(1, '10:00'), 'Queda 1 min · vence 10:00');
    expect(es.verificacionQuedan(42, '10:00'), 'Quedan 42 min · vence 10:00');
    expect(
      es.verificacionSancionSugerida(r'$3.00', '', 1),
      r'Sanción sugerida: $3.00 · 1 min excedido',
    );
    expect(
      es.verificacionSancionSugerida(r'$5.00', ' + cepo', 40),
      r'Sanción sugerida: $5.00 + cepo · 40 min excedidos',
    );
    expect(en.verificacionQuedan(1, '10:00'), '1 min left · expires 10:00');
  });

  testWidgets('con el teléfono en español el botón principal está en español', (
    tester,
  ) async {
    await montarApp(tester, rutas: rutasConductor());
    expect(find.text('Iniciar parqueo'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsOneWidget);
  });

  testWidgets('con el teléfono en inglés la misma pantalla cambia de idioma', (
    tester,
  ) async {
    await montarApp(
      tester,
      rutas: rutasConductor(),
      idiomas: const <Locale>[Locale('en', 'US')],
    );
    expect(find.text('Start parking'), findsOneWidget);
    expect(find.text('Available balance'), findsOneWidget);
    expect(find.text('Iniciar parqueo'), findsNothing);
  });

  testWidgets('un idioma no soportado cae al español', (tester) async {
    await montarApp(
      tester,
      rutas: rutasConductor(),
      idiomas: const <Locale>[Locale('fr', 'FR')],
    );
    expect(find.text('Iniciar parqueo'), findsOneWidget);
  });
}
