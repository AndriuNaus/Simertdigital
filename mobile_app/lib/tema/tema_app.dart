import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../modelos/estado_simert.dart';

/// Azul institucional del Municipio de Loja (GPE S6).
///
/// Se usa como `seedColor` para que Material 3 derive toda la paleta tonal.
const Color azulInstitucionalLoja = Color(0xFF004B87);

/// Extensión de tema con los colores semánticos de los estados del SIMERT.
///
/// Cada estado expone un par `fondo` + `texto` pensado para insignias
/// (badges). Todos los pares cumplen WCAG AA (>= 4.5:1) en claro y oscuro;
/// las razones exactas se documentan en el `README.md` y se verifican en
/// `test/tema_contraste_test.dart`.
@immutable
class SimertEstadoColors extends ThemeExtension<SimertEstadoColors> {
  const SimertEstadoColors({
    required this.activoFondo,
    required this.activoTexto,
    required this.enGraciaFondo,
    required this.enGraciaTexto,
    required this.vencidoFondo,
    required this.vencidoTexto,
    required this.sinSesionFondo,
    required this.sinSesionTexto,
  });

  final Color activoFondo;
  final Color activoTexto;
  final Color enGraciaFondo;
  final Color enGraciaTexto;
  final Color vencidoFondo;
  final Color vencidoTexto;
  final Color sinSesionFondo;
  final Color sinSesionTexto;

  /// Paleta semántica para [Brightness.light].
  static const SimertEstadoColors claro = SimertEstadoColors(
    activoFondo: Color(0xFFD7F0DC),
    activoTexto: Color(0xFF14532D),
    enGraciaFondo: Color(0xFFFFF1CC),
    enGraciaTexto: Color(0xFF6E4700),
    vencidoFondo: Color(0xFFFFDAD6),
    vencidoTexto: Color(0xFF8C1D18),
    sinSesionFondo: Color(0xFFE3E9F0),
    sinSesionTexto: Color(0xFF33475B),
  );

  /// Paleta semántica para [Brightness.dark].
  static const SimertEstadoColors oscuro = SimertEstadoColors(
    activoFondo: Color(0xFF0F3D26),
    activoTexto: Color(0xFF9BE7B8),
    enGraciaFondo: Color(0xFF4A3512),
    enGraciaTexto: Color(0xFFFFD98A),
    vencidoFondo: Color(0xFF5C1D1A),
    vencidoTexto: Color(0xFFFFB4AB),
    sinSesionFondo: Color(0xFF2C3A46),
    sinSesionTexto: Color(0xFFC9D8E5),
  );

  /// Devuelve el par fondo/texto correspondiente a [estado].
  ({Color fondo, Color texto}) coloresPara(EstadoSimert estado) {
    return switch (estado) {
      EstadoSimert.activo => (fondo: activoFondo, texto: activoTexto),
      EstadoSimert.enGracia => (fondo: enGraciaFondo, texto: enGraciaTexto),
      EstadoSimert.vencido => (fondo: vencidoFondo, texto: vencidoTexto),
      EstadoSimert.sinSesion => (fondo: sinSesionFondo, texto: sinSesionTexto),
    };
  }

  /// Razón de contraste WCAG 2.1 entre dos colores opacos.
  ///
  /// Fórmula oficial: `(L1 + 0.05) / (L2 + 0.05)` con `L` en luminancia
  /// relativa. AA exige >= 4.5:1 para texto normal y AAA >= 7:1.
  static double razonContraste(Color a, Color b) {
    final luminanciaA = _luminanciaRelativa(a);
    final luminanciaB = _luminanciaRelativa(b);
    final masClaro = math.max(luminanciaA, luminanciaB);
    final masOscuro = math.min(luminanciaA, luminanciaB);
    return (masClaro + 0.05) / (masOscuro + 0.05);
  }

  static double _luminanciaRelativa(Color color) {
    double lineal(double canal) {
      return canal <= 0.03928
          ? canal / 12.92
          : math.pow((canal + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * lineal(color.r) +
        0.7152 * lineal(color.g) +
        0.0722 * lineal(color.b);
  }

  /// Representación `#RRGGBB` usada en la documentación de contraste.
  static String aHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  SimertEstadoColors copyWith({
    Color? activoFondo,
    Color? activoTexto,
    Color? enGraciaFondo,
    Color? enGraciaTexto,
    Color? vencidoFondo,
    Color? vencidoTexto,
    Color? sinSesionFondo,
    Color? sinSesionTexto,
  }) {
    return SimertEstadoColors(
      activoFondo: activoFondo ?? this.activoFondo,
      activoTexto: activoTexto ?? this.activoTexto,
      enGraciaFondo: enGraciaFondo ?? this.enGraciaFondo,
      enGraciaTexto: enGraciaTexto ?? this.enGraciaTexto,
      vencidoFondo: vencidoFondo ?? this.vencidoFondo,
      vencidoTexto: vencidoTexto ?? this.vencidoTexto,
      sinSesionFondo: sinSesionFondo ?? this.sinSesionFondo,
      sinSesionTexto: sinSesionTexto ?? this.sinSesionTexto,
    );
  }

  @override
  SimertEstadoColors lerp(ThemeExtension<SimertEstadoColors>? other, double t) {
    if (other is! SimertEstadoColors) {
      return this;
    }
    return SimertEstadoColors(
      activoFondo: Color.lerp(activoFondo, other.activoFondo, t)!,
      activoTexto: Color.lerp(activoTexto, other.activoTexto, t)!,
      enGraciaFondo: Color.lerp(enGraciaFondo, other.enGraciaFondo, t)!,
      enGraciaTexto: Color.lerp(enGraciaTexto, other.enGraciaTexto, t)!,
      vencidoFondo: Color.lerp(vencidoFondo, other.vencidoFondo, t)!,
      vencidoTexto: Color.lerp(vencidoTexto, other.vencidoTexto, t)!,
      sinSesionFondo: Color.lerp(sinSesionFondo, other.sinSesionFondo, t)!,
      sinSesionTexto: Color.lerp(sinSesionTexto, other.sinSesionTexto, t)!,
    );
  }
}

/// Familia declarada en `pubspec.yaml` (`fonts:`), con pesos 400 y 700.
const String familiaTipografica = 'Lato';

/// Única función que construye el tema; `temaClaro` y `temaOscuro` salen de
/// aquí para garantizar que ambos modos compartan estructura, tipografía y
/// componentes. Solo cambia la [Brightness] y la paleta semántica.
ThemeData construirTema(Brightness brillo) {
  final bool esOscuro = brillo == Brightness.dark;
  final ColorScheme esquema = ColorScheme.fromSeed(
    seedColor: azulInstitucionalLoja,
    brightness: brillo,
  );
  final SimertEstadoColors estados = esOscuro
      ? SimertEstadoColors.oscuro
      : SimertEstadoColors.claro;
  // GPE S7: la fuente del cliente se aplica aquí, una sola vez. Todo el
  // textTheme (y los estilos que derivan de base.textTheme) usan Lato.
  final ThemeData base = ThemeData(
    colorScheme: esquema,
    useMaterial3: true,
    fontFamily: familiaTipografica,
  );

  return base.copyWith(
    scaffoldBackgroundColor: esquema.surface,
    textTheme: base.textTheme.apply(
      bodyColor: esquema.onSurface,
      displayColor: esquema.onSurface,
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: esquema.surface,
      foregroundColor: esquema.onSurface,
      elevation: 0,
      scrolledUnderElevation: 3,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: esquema.onSurface,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: esquema.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: esquema.outlineVariant),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: esquema.surfaceContainer,
      indicatorColor: esquema.secondaryContainer,
      elevation: 3,
      labelTextStyle: WidgetStateProperty.resolveWith((estadosWidget) {
        final bool seleccionado = estadosWidget.contains(WidgetState.selected);
        return base.textTheme.labelMedium?.copyWith(
          color: seleccionado ? esquema.onSurface : esquema.onSurfaceVariant,
          fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: esquema.surfaceContainer,
      indicatorColor: esquema.secondaryContainer,
      selectedIconTheme: IconThemeData(color: esquema.onSecondaryContainer),
      unselectedIconTheme: IconThemeData(color: esquema.onSurfaceVariant),
      selectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: esquema.onSurface,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: esquema.onSurfaceVariant,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: esquema.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      prefixIconColor: esquema.onSurfaceVariant,
      suffixIconColor: esquema.onSurfaceVariant,
      hintStyle: base.textTheme.bodyMedium?.copyWith(
        color: esquema.onSurfaceVariant,
      ),
      labelStyle: base.textTheme.bodyMedium?.copyWith(
        color: esquema.onSurfaceVariant,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: esquema.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: esquema.primary, width: 2),
      ),
    ),
    dividerTheme: DividerThemeData(color: esquema.outlineVariant, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: esquema.inverseSurface,
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(
        color: esquema.onInverseSurface,
      ),
    ),
    extensions: <ThemeExtension<dynamic>>[estados],
  );
}

/// Tema claro derivado de [azulInstitucionalLoja].
final ThemeData temaClaro = construirTema(Brightness.light);

/// Tema oscuro derivado de [azulInstitucionalLoja].
final ThemeData temaOscuro = construirTema(Brightness.dark);
