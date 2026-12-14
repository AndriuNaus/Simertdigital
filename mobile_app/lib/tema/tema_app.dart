import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../modelos/estado_simert.dart';

/// Rojo institucional del diseño "SIMERT Digital – Pantallas de la app".
const Color rojoSimert = Color(0xFFC80F2E);

/// Amarillo de la franja, el saldo y los botones secundarios del diseño.
const Color amarilloSimert = Color(0xFFF4C400);

/// Familia declarada en `pubspec.yaml` (`fonts:`), con pesos 400 y 700
/// (GPE S7). Se aplica una sola vez con `fontFamily` en [construirTema]; los
/// títulos usan la negrita real (700), nunca pesos sin archivo propio.
const String familiaTipografica = 'Lato';

/// Colores de marca del diseño que no encajan en el `ColorScheme` de
/// Material: cabeceras, franja amarilla, tarjetas blancas, mapa y avisos.
///
/// Las pantallas toman todos sus colores de aquí, del `ColorScheme` o de
/// [SimertEstadoColors]; no hay colores quemados en `pantallas/` ni en
/// `widgets/`.
@immutable
class SimertMarca extends ThemeExtension<SimertMarca> {
  const SimertMarca({
    required this.cabecera,
    required this.cabeceraOscura,
    required this.cabeceraControlador,
    required this.sobreCabecera,
    required this.sobreCabeceraSuave,
    required this.franja,
    required this.rojo,
    required this.sobreRojo,
    required this.amarillo,
    required this.sobreAmarillo,
    required this.negro,
    required this.sobreNegro,
    required this.verde,
    required this.sobreVerde,
    required this.verdeTexto,
    required this.tarjeta,
    required this.tarjetaSuave,
    required this.borde,
    required this.enlace,
    required this.rosa,
    required this.sobreRosa,
    required this.aviso,
    required this.sobreAviso,
    required this.bordeAviso,
    required this.mapaFondo,
    required this.mapaCalle,
    required this.mapaZona,
    required this.textoSuave,
    required this.barraNavegacion,
  });

  /// Fondo rojo de las cabeceras.
  final Color cabecera;

  /// Rojo profundo de la pantalla "Iniciar parqueo".
  final Color cabeceraOscura;

  /// Cabecera negra del controlador municipal.
  final Color cabeceraControlador;
  final Color sobreCabecera;
  final Color sobreCabeceraSuave;

  /// Franja amarilla bajo las cabeceras.
  final Color franja;
  final Color rojo;
  final Color sobreRojo;
  final Color amarillo;
  final Color sobreAmarillo;
  final Color negro;
  final Color sobreNegro;
  final Color verde;
  final Color sobreVerde;

  /// Verde para textos ("Estás dentro de una zona tarifada").
  final Color verdeTexto;

  /// Tarjetas blancas sobre el fondo hueso.
  final Color tarjeta;

  /// Cajas grises dentro de las tarjetas (Vehículo / Zona).
  final Color tarjetaSuave;
  final Color borde;

  /// Enlaces subrayados ("¿Olvidaste tu contraseña?").
  final Color enlace;

  /// Fondo rosado de los íconos (auto, ubicación, motivo).
  final Color rosa;
  final Color sobreRosa;

  /// Aviso amarillo ("Activa el NFC…", "¿Se despegó tu sticker?").
  final Color aviso;
  final Color sobreAviso;
  final Color bordeAviso;
  final Color mapaFondo;
  final Color mapaCalle;
  final Color mapaZona;
  final Color textoSuave;
  final Color barraNavegacion;

  static const SimertMarca claro = SimertMarca(
    cabecera: rojoSimert,
    cabeceraOscura: Color(0xFFA60C26),
    cabeceraControlador: Color(0xFF1C1B19),
    sobreCabecera: Color(0xFFFFFFFF),
    sobreCabeceraSuave: Color(0xFFFFE3E8),
    franja: amarilloSimert,
    rojo: rojoSimert,
    sobreRojo: Color(0xFFFFFFFF),
    amarillo: amarilloSimert,
    sobreAmarillo: Color(0xFF1C1B19),
    negro: Color(0xFF1C1B19),
    sobreNegro: Color(0xFFFFFFFF),
    verde: Color(0xFF1B6E40),
    sobreVerde: Color(0xFFFFFFFF),
    verdeTexto: Color(0xFF1B6E40),
    tarjeta: Color(0xFFFFFFFF),
    tarjetaSuave: Color(0xFFF3F1EC),
    borde: Color(0xFFE3E0D8),
    enlace: Color(0xFFB00D28),
    rosa: Color(0xFFFBE4E8),
    sobreRosa: rojoSimert,
    aviso: Color(0xFFFFF4C7),
    sobreAviso: Color(0xFF3D3200),
    bordeAviso: Color(0xFFF4C400),
    mapaFondo: Color(0xFFE9E5DD),
    mapaCalle: Color(0xFFFFFFFF),
    mapaZona: rojoSimert,
    textoSuave: Color(0xFF5F5B54),
    barraNavegacion: Color(0xFFFFFFFF),
  );

  static const SimertMarca oscuro = SimertMarca(
    cabecera: Color(0xFFA30D26),
    cabeceraOscura: Color(0xFF7E0A1E),
    cabeceraControlador: Color(0xFF0E0D0C),
    sobreCabecera: Color(0xFFFFFFFF),
    sobreCabeceraSuave: Color(0xFFFFD5DC),
    franja: amarilloSimert,
    rojo: rojoSimert,
    sobreRojo: Color(0xFFFFFFFF),
    amarillo: amarilloSimert,
    sobreAmarillo: Color(0xFF1C1B19),
    negro: Color(0xFF3A3834),
    sobreNegro: Color(0xFFFFFFFF),
    verde: Color(0xFF1B6E40),
    sobreVerde: Color(0xFFFFFFFF),
    verdeTexto: Color(0xFF86D9A8),
    tarjeta: Color(0xFF1F1E1C),
    tarjetaSuave: Color(0xFF2A2926),
    borde: Color(0xFF3A3834),
    enlace: Color(0xFFFF9AA8),
    rosa: Color(0xFF4A1A23),
    sobreRosa: Color(0xFFFF9AA8),
    aviso: Color(0xFF3A3114),
    sobreAviso: Color(0xFFFFE597),
    bordeAviso: Color(0xFF8A7310),
    mapaFondo: Color(0xFF2A2926),
    mapaCalle: Color(0xFF3D3B37),
    mapaZona: Color(0xFFFF6B80),
    textoSuave: Color(0xFFBDB8AE),
    barraNavegacion: Color(0xFF1A1918),
  );

  @override
  SimertMarca copyWith() => this;

  @override
  SimertMarca lerp(ThemeExtension<SimertMarca>? other, double t) {
    if (other is! SimertMarca) {
      return this;
    }
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SimertMarca(
      cabecera: l(cabecera, other.cabecera),
      cabeceraOscura: l(cabeceraOscura, other.cabeceraOscura),
      cabeceraControlador: l(cabeceraControlador, other.cabeceraControlador),
      sobreCabecera: l(sobreCabecera, other.sobreCabecera),
      sobreCabeceraSuave: l(sobreCabeceraSuave, other.sobreCabeceraSuave),
      franja: l(franja, other.franja),
      rojo: l(rojo, other.rojo),
      sobreRojo: l(sobreRojo, other.sobreRojo),
      amarillo: l(amarillo, other.amarillo),
      sobreAmarillo: l(sobreAmarillo, other.sobreAmarillo),
      negro: l(negro, other.negro),
      sobreNegro: l(sobreNegro, other.sobreNegro),
      verde: l(verde, other.verde),
      sobreVerde: l(sobreVerde, other.sobreVerde),
      verdeTexto: l(verdeTexto, other.verdeTexto),
      tarjeta: l(tarjeta, other.tarjeta),
      tarjetaSuave: l(tarjetaSuave, other.tarjetaSuave),
      borde: l(borde, other.borde),
      enlace: l(enlace, other.enlace),
      rosa: l(rosa, other.rosa),
      sobreRosa: l(sobreRosa, other.sobreRosa),
      aviso: l(aviso, other.aviso),
      sobreAviso: l(sobreAviso, other.sobreAviso),
      bordeAviso: l(bordeAviso, other.bordeAviso),
      mapaFondo: l(mapaFondo, other.mapaFondo),
      mapaCalle: l(mapaCalle, other.mapaCalle),
      mapaZona: l(mapaZona, other.mapaZona),
      textoSuave: l(textoSuave, other.textoSuave),
      barraNavegacion: l(barraNavegacion, other.barraNavegacion),
    );
  }
}

/// Atajo: `context.marca` en lugar de `Theme.of(context).extension…`.
extension MarcaContexto on BuildContext {
  SimertMarca get marca => Theme.of(this).extension<SimertMarca>()!;
}

/// Extensión de tema con los colores semánticos de los estados del SIMERT.
///
/// Cada estado expone un par `fondo` + `texto` pensado para insignias
/// (badges) y para la cabecera del resultado de verificación. Todos los
/// pares cumplen WCAG AA (>= 4.5:1) en claro y oscuro; se verifican en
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
    required this.activoSolido,
    required this.enGraciaSolido,
    required this.vencidoSolido,
    required this.sinSesionSolido,
  });

  final Color activoFondo;
  final Color activoTexto;
  final Color enGraciaFondo;
  final Color enGraciaTexto;
  final Color vencidoFondo;
  final Color vencidoTexto;
  final Color sinSesionFondo;
  final Color sinSesionTexto;

  /// Fondos sólidos de la cabecera de "Resultado de verificación"
  /// (pantallas 11 y 12 del PDF); el texto sobre ellos es blanco.
  final Color activoSolido;
  final Color enGraciaSolido;
  final Color vencidoSolido;
  final Color sinSesionSolido;

  /// Paleta semántica para [Brightness.light].
  static const SimertEstadoColors claro = SimertEstadoColors(
    activoFondo: Color(0xFFDCF1E4),
    activoTexto: Color(0xFF14532D),
    enGraciaFondo: Color(0xFFFFE6CC),
    enGraciaTexto: Color(0xFF6B3300),
    vencidoFondo: Color(0xFFC80F2E),
    vencidoTexto: Color(0xFFFFFFFF),
    sinSesionFondo: Color(0xFFFFF1B8),
    sinSesionTexto: Color(0xFF4D3D00),
    activoSolido: Color(0xFF1B6E40),
    enGraciaSolido: Color(0xFFA14A00),
    vencidoSolido: Color(0xFFC80F2E),
    sinSesionSolido: Color(0xFF1C1B19),
  );

  /// Paleta semántica para [Brightness.dark].
  static const SimertEstadoColors oscuro = SimertEstadoColors(
    activoFondo: Color(0xFF0F3D26),
    activoTexto: Color(0xFF9BE7B8),
    enGraciaFondo: Color(0xFF4A2A0C),
    enGraciaTexto: Color(0xFFFFCB94),
    vencidoFondo: Color(0xFFC80F2E),
    vencidoTexto: Color(0xFFFFFFFF),
    sinSesionFondo: Color(0xFF453A0E),
    sinSesionTexto: Color(0xFFFFE58A),
    activoSolido: Color(0xFF1B6E40),
    enGraciaSolido: Color(0xFFA14A00),
    vencidoSolido: Color(0xFFA30D26),
    sinSesionSolido: Color(0xFF2C2A27),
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

  /// Fondo sólido de la cabecera del resultado (texto blanco encima).
  Color solidoPara(EstadoSimert estado) {
    return switch (estado) {
      EstadoSimert.activo => activoSolido,
      EstadoSimert.enGracia => enGraciaSolido,
      EstadoSimert.vencido => vencidoSolido,
      EstadoSimert.sinSesion => sinSesionSolido,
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
      activoSolido: activoSolido,
      enGraciaSolido: enGraciaSolido,
      vencidoSolido: vencidoSolido,
      sinSesionSolido: sinSesionSolido,
    );
  }

  @override
  SimertEstadoColors lerp(ThemeExtension<SimertEstadoColors>? other, double t) {
    if (other is! SimertEstadoColors) {
      return this;
    }
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SimertEstadoColors(
      activoFondo: l(activoFondo, other.activoFondo),
      activoTexto: l(activoTexto, other.activoTexto),
      enGraciaFondo: l(enGraciaFondo, other.enGraciaFondo),
      enGraciaTexto: l(enGraciaTexto, other.enGraciaTexto),
      vencidoFondo: l(vencidoFondo, other.vencidoFondo),
      vencidoTexto: l(vencidoTexto, other.vencidoTexto),
      sinSesionFondo: l(sinSesionFondo, other.sinSesionFondo),
      sinSesionTexto: l(sinSesionTexto, other.sinSesionTexto),
      activoSolido: l(activoSolido, other.activoSolido),
      enGraciaSolido: l(enGraciaSolido, other.enGraciaSolido),
      vencidoSolido: l(vencidoSolido, other.vencidoSolido),
      sinSesionSolido: l(sinSesionSolido, other.sinSesionSolido),
    );
  }
}

ColorScheme _esquema(Brightness brillo) {
  final ColorScheme base = ColorScheme.fromSeed(
    seedColor: rojoSimert,
    brightness: brillo,
  );
  if (brillo == Brightness.light) {
    return base.copyWith(
      primary: rojoSimert,
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: const Color(0xFFFBE4E8),
      onPrimaryContainer: const Color(0xFF7A0A1C),
      secondary: amarilloSimert,
      onSecondary: const Color(0xFF1C1B19),
      secondaryContainer: const Color(0xFFFFF4C7),
      onSecondaryContainer: const Color(0xFF3D3200),
      tertiary: const Color(0xFF1B6E40),
      onTertiary: const Color(0xFFFFFFFF),
      tertiaryContainer: const Color(0xFFDCF1E4),
      onTertiaryContainer: const Color(0xFF14532D),
      error: const Color(0xFFB00D28),
      onError: const Color(0xFFFFFFFF),
      errorContainer: const Color(0xFFFBE4E8),
      onErrorContainer: const Color(0xFF7A0A1C),
      surface: const Color(0xFFF6F5F1),
      onSurface: const Color(0xFF1C1B19),
      onSurfaceVariant: const Color(0xFF5F5B54),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFFFFFFF),
      surfaceContainer: const Color(0xFFF3F1EC),
      surfaceContainerHigh: const Color(0xFFEEECE6),
      surfaceContainerHighest: const Color(0xFFE9E6DF),
      outline: const Color(0xFF8E8A82),
      outlineVariant: const Color(0xFFE3E0D8),
      inverseSurface: const Color(0xFF1C1B19),
      onInverseSurface: const Color(0xFFF6F5F1),
    );
  }
  return base.copyWith(
    primary: const Color(0xFFFF8A98),
    onPrimary: const Color(0xFF5A0010),
    primaryContainer: const Color(0xFF4A1A23),
    onPrimaryContainer: const Color(0xFFFFD9DE),
    secondary: amarilloSimert,
    onSecondary: const Color(0xFF1C1B19),
    secondaryContainer: const Color(0xFF3A3114),
    onSecondaryContainer: const Color(0xFFFFE597),
    tertiary: const Color(0xFF86D9A8),
    onTertiary: const Color(0xFF00391F),
    tertiaryContainer: const Color(0xFF0F3D26),
    onTertiaryContainer: const Color(0xFF9BE7B8),
    error: const Color(0xFFFFB4AB),
    onError: const Color(0xFF690005),
    errorContainer: const Color(0xFF5C1D1A),
    onErrorContainer: const Color(0xFFFFDAD6),
    surface: const Color(0xFF141312),
    onSurface: const Color(0xFFECE9E3),
    onSurfaceVariant: const Color(0xFFBDB8AE),
    surfaceContainerLowest: const Color(0xFF0F0E0D),
    surfaceContainerLow: const Color(0xFF1F1E1C),
    surfaceContainer: const Color(0xFF242320),
    surfaceContainerHigh: const Color(0xFF2A2926),
    surfaceContainerHighest: const Color(0xFF33312D),
    outline: const Color(0xFF8E8A82),
    outlineVariant: const Color(0xFF3A3834),
    inverseSurface: const Color(0xFFECE9E3),
    onInverseSurface: const Color(0xFF1C1B19),
  );
}

TextTheme _textos(TextTheme base) {
  TextStyle? titulo(TextStyle? estilo, FontWeight peso) =>
      estilo?.copyWith(fontWeight: peso);
  return base.copyWith(
    displayLarge: titulo(base.displayLarge, FontWeight.w700),
    displayMedium: titulo(base.displayMedium, FontWeight.w700),
    displaySmall: titulo(base.displaySmall, FontWeight.w700),
    headlineLarge: titulo(base.headlineLarge, FontWeight.w700),
    headlineMedium: titulo(base.headlineMedium, FontWeight.w700),
    headlineSmall: titulo(base.headlineSmall, FontWeight.w700),
    titleLarge: titulo(base.titleLarge, FontWeight.w700),
  );
}

/// Única función que construye el tema; `temaClaro` y `temaOscuro` salen de
/// aquí para garantizar que ambos modos compartan estructura, tipografía y
/// componentes. Solo cambian la [Brightness] y las paletas.
ThemeData construirTema(Brightness brillo) {
  final bool esOscuro = brillo == Brightness.dark;
  final ColorScheme esquema = _esquema(brillo);
  final SimertMarca marca = esOscuro ? SimertMarca.oscuro : SimertMarca.claro;
  final SimertEstadoColors estados = esOscuro
      ? SimertEstadoColors.oscuro
      : SimertEstadoColors.claro;
  final ThemeData base = ThemeData(
    colorScheme: esquema,
    useMaterial3: true,
    // GPE S7: la fuente del cliente se aplica aquí, una sola vez.
    fontFamily: familiaTipografica,
  );
  final TextTheme textos = _textos(
    base.textTheme.apply(
      bodyColor: esquema.onSurface,
      displayColor: esquema.onSurface,
    ),
  );
  final RoundedRectangleBorder forma14 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  final TextStyle? estiloBoton = textos.titleMedium?.copyWith(
    fontWeight: FontWeight.w700,
  );

  return base.copyWith(
    scaffoldBackgroundColor: esquema.surface,
    textTheme: textos,
    appBarTheme: AppBarThemeData(
      backgroundColor: marca.cabecera,
      foregroundColor: marca.sobreCabecera,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textos.titleLarge?.copyWith(color: marca.sobreCabecera),
    ),
    cardTheme: CardThemeData(
      color: marca.tarjeta,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: marca.borde),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: marca.barraNavegacion,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      elevation: 0,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith((estadosWidget) {
        final bool seleccionado = estadosWidget.contains(WidgetState.selected);
        return IconThemeData(
          color: seleccionado ? esquema.primary : marca.textoSuave,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((estadosWidget) {
        final bool seleccionado = estadosWidget.contains(WidgetState.selected);
        return textos.labelMedium?.copyWith(
          color: seleccionado ? esquema.primary : marca.textoSuave,
          fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: marca.barraNavegacion,
      indicatorColor: marca.rosa,
      selectedIconTheme: IconThemeData(color: esquema.primary),
      unselectedIconTheme: IconThemeData(color: marca.textoSuave),
      selectedLabelTextStyle: textos.labelMedium?.copyWith(
        color: esquema.primary,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: textos.labelMedium?.copyWith(
        color: marca.textoSuave,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: marca.tarjeta,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      prefixIconColor: marca.textoSuave,
      suffixIconColor: marca.textoSuave,
      hintStyle: textos.bodyLarge?.copyWith(color: marca.textoSuave),
      labelStyle: textos.bodyMedium?.copyWith(color: marca.textoSuave),
      floatingLabelStyle: textos.bodyMedium?.copyWith(
        color: esquema.onSurface,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: marca.borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: marca.borde, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: marca.rojo, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.error, width: 2),
      ),
    ),
    dividerTheme: DividerThemeData(color: marca.borde, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: marca.rojo,
        foregroundColor: marca.sobreRojo,
        disabledBackgroundColor: marca.borde,
        disabledForegroundColor: marca.textoSuave,
        minimumSize: const Size.fromHeight(54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: estiloBoton,
        shape: forma14,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: esOscuro ? esquema.primary : marca.rojo,
        backgroundColor: marca.tarjeta,
        minimumSize: const Size.fromHeight(50),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: BorderSide(color: marca.rojo, width: 1.4),
        textStyle: estiloBoton,
        shape: forma14,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: marca.enlace,
        textStyle: textos.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: marca.tarjetaSuave,
        foregroundColor: marca.textoSuave,
        selectedBackgroundColor: marca.tarjeta,
        selectedForegroundColor: esOscuro ? esquema.primary : marca.rojo,
        side: BorderSide(color: marca.borde),
        textStyle: textos.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: marca.tarjeta,
      selectedColor: marca.rosa,
      side: BorderSide(color: marca.borde),
      labelStyle: textos.labelLarge?.copyWith(color: esquema.onSurface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? marca.rojo : null,
      ),
      checkColor: WidgetStatePropertyAll<Color>(marca.sobreRojo),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: marca.rojo,
      linearTrackColor: marca.borde,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: marca.tarjeta,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: textos.titleLarge,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: marca.tarjeta,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: esquema.inverseSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentTextStyle: textos.bodyMedium?.copyWith(
        color: esquema.onInverseSurface,
      ),
    ),
    extensions: <ThemeExtension<dynamic>>[estados, marca],
  );
}

/// Tema claro del diseño SIMERT Digital.
final ThemeData temaClaro = construirTema(Brightness.light);

/// Tema oscuro del diseño SIMERT Digital.
final ThemeData temaOscuro = construirTema(Brightness.dark);
