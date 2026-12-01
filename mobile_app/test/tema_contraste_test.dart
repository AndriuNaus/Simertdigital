import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simert_movil/modelos/estado_simert.dart';
import 'package:simert_movil/tema/tema_app.dart';

void main() {
  group('Tema SIMERT GPE S6', () {
    test('temaClaro y temaOscuro salen de construirTema(Brightness)', () {
      expect(temaClaro.colorScheme.brightness, Brightness.light);
      expect(temaOscuro.colorScheme.brightness, Brightness.dark);
      expect(temaClaro.useMaterial3, isTrue);
      expect(temaOscuro.useMaterial3, isTrue);

      // La semilla institucional se refleja en el esquema generado.
      expect(temaClaro.colorScheme.primary, isNot(equals(Colors.transparent)));
      expect(temaClaro.extension<SimertEstadoColors>(), isNotNull);
      expect(temaOscuro.extension<SimertEstadoColors>(), isNotNull);
    });

    test('texto principal y secundario cumplen WCAG AA en ambos modos', () {
      for (final Brightness brillo in Brightness.values) {
        final ThemeData tema = construirTema(brillo);
        final ColorScheme esquema = tema.colorScheme;

        final double principal = SimertEstadoColors.razonContraste(
          esquema.onSurface,
          esquema.surface,
        );
        final double secundario = SimertEstadoColors.razonContraste(
          esquema.onSurfaceVariant,
          esquema.surface,
        );

        debugPrint(
          '[${brillo.name}] texto principal '
          '${SimertEstadoColors.aHex(esquema.onSurface)} sobre '
          '${SimertEstadoColors.aHex(esquema.surface)} = '
          '${principal.toStringAsFixed(2)}:1',
        );
        debugPrint(
          '[${brillo.name}] texto secundario '
          '${SimertEstadoColors.aHex(esquema.onSurfaceVariant)} sobre '
          '${SimertEstadoColors.aHex(esquema.surface)} = '
          '${secundario.toStringAsFixed(2)}:1',
        );

        expect(principal, greaterThanOrEqualTo(4.5));
        expect(secundario, greaterThanOrEqualTo(4.5));
      }
    });

    test('badges de estado cumplen WCAG AA en ambos modos', () {
      for (final Brightness brillo in Brightness.values) {
        final ThemeData tema = construirTema(brillo);
        final SimertEstadoColors colores =
            tema.extension<SimertEstadoColors>()!;

        for (final EstadoSimert estado in EstadoSimert.values) {
          final ({Color fondo, Color texto}) par =
              colores.coloresPara(estado);
          final double razon = SimertEstadoColors.razonContraste(
            par.texto,
            par.fondo,
          );

          debugPrint(
            '[${brillo.name}] ${estado.etiqueta}: '
            '${SimertEstadoColors.aHex(par.texto)} sobre '
            '${SimertEstadoColors.aHex(par.fondo)} = '
            '${razon.toStringAsFixed(2)}:1',
          );

          expect(
            razon,
            greaterThanOrEqualTo(4.5),
            reason:
                '${estado.etiqueta} no cumple AA en modo ${brillo.name}',
          );
        }
      }
    });
  });
}
