/// Rutas de las imágenes de la app, en un solo lugar (GPE S7).
///
/// Ninguna pantalla escribe `assets/...`: piden la imagen por su nombre
/// lógico (`Imagenes.logo`). Cada constante apunta al archivo base (1.0x);
/// Flutter elige solo la variante de `2.0x/` o `3.0x/` según la densidad.
abstract final class Imagenes {
  static const String _marca = 'assets/images/marca';

  /// Logotipo para fondos claros (modo claro).
  static const String logo = '$_marca/logo_simert.png';

  /// Logotipo para fondos oscuros (modo oscuro).
  static const String logoOscuro = '$_marca/logo_simert_oscuro.png';
}
