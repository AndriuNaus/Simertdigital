import 'package:flutter/material.dart';

import '../idioma/notificador_idioma.dart';
import '../l10n/app_localizations.dart';

/// Menú de la AppBar: Idioma del teléfono, Español o English.
///
/// Escribe en [notificadorIdioma]; `MaterialApp` lo escucha con un
/// `ValueListenableBuilder` y reconstruye la app en el idioma elegido.
class SelectorIdioma extends StatelessWidget {
  const SelectorIdioma({super.key});

  // Clave de la opción "Idioma del teléfono" (el menú no acepta null).
  static const String _telefono = '';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final Map<String, String> opciones = <String, String>{
      _telefono: l.idiomaTelefono,
      'es': l.idiomaEspanol,
      'en': l.idiomaIngles,
    };
    return ValueListenableBuilder<Locale?>(
      valueListenable: notificadorIdioma,
      builder: (context, actual, _) {
        final String clave = actual?.languageCode ?? _telefono;
        return PopupMenuButton<String>(
          tooltip: l.idiomaTooltip(opciones[clave]!),
          icon: const Icon(Icons.translate),
          initialValue: clave,
          onSelected: (valor) => notificadorIdioma.value = valor == _telefono
              ? null
              : Locale(valor),
          itemBuilder: (context) => <PopupMenuEntry<String>>[
            for (final MapEntry<String, String> o in opciones.entries)
              CheckedPopupMenuItem<String>(
                value: o.key,
                checked: o.key == clave,
                child: Text(o.value),
              ),
          ],
        );
      },
    );
  }
}
