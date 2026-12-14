import 'package:flutter/material.dart';

/// Idioma elegido dentro de la app (reto GPE S7).
///
/// `null` significa "Idioma del teléfono": `MaterialApp` recibe `locale: null`
/// y resuelve con el idioma del sistema contra `supportedLocales`. Cualquier
/// otro valor fuerza ese idioma solo en esta app.
final ValueNotifier<Locale?> notificadorIdioma = ValueNotifier<Locale?>(null);
