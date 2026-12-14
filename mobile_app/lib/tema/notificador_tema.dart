import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Notificador global del modo de tema elegido por el usuario.
///
/// Se inicializa en [ThemeMode.system] y lo consume `MaterialApp` mediante
/// `ValueListenableBuilder`; el selector de la AppBar solo cambia su valor.
final ValueNotifier<ThemeMode> notificadorTema = ValueNotifier<ThemeMode>(
  ThemeMode.system,
);

String etiquetaModoTema(ThemeMode modo, AppLocalizations l) {
  return switch (modo) {
    ThemeMode.system => l.temaSistema,
    ThemeMode.light => l.temaClaro,
    ThemeMode.dark => l.temaOscuro,
  };
}

IconData iconoModoTema(ThemeMode modo) {
  return switch (modo) {
    ThemeMode.system => Icons.brightness_auto_outlined,
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
  };
}
