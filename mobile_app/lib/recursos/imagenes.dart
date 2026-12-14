import 'package:flutter/material.dart';

/// Rutas de las imágenes de la app en un solo lugar (clave lógica).
/// Nunca se pide la variante 2.0x o 3.0x: Flutter la elige por densidad.
abstract final class Imagenes {
  static const _carpeta = 'assets/images';

  static const logoClaro = '$_carpeta/logo_simert.png';
  static const logoOscuro = '$_carpeta/logo_simert_oscuro.png';

  /// Logotipo según el modo del tema actual.
  static String logo(Brightness brillo) =>
      brillo == Brightness.dark ? logoOscuro : logoClaro;
}
