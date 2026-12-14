import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../tema/notificador_tema.dart';

/// Selector de tema de la AppBar: Sistema, Claro u Oscuro.
///
/// No guarda estado propio: escucha [notificadorTema] y escribe en él, de modo
/// que `MaterialApp` y este menú siempre muestran el mismo modo.
class SelectorTema extends StatelessWidget {
  const SelectorTema({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: notificadorTema,
      builder: (context, modoActual, _) {
        final AppLocalizations l = AppLocalizations.of(context);
        return PopupMenuButton<ThemeMode>(
          tooltip: l.temaTooltip(etiquetaModoTema(modoActual, l)),
          icon: Icon(iconoModoTema(modoActual)),
          initialValue: modoActual,
          onSelected: (nuevoModo) => notificadorTema.value = nuevoModo,
          itemBuilder: (context) {
            return <PopupMenuEntry<ThemeMode>>[
              for (final ThemeMode modo in ThemeMode.values)
                CheckedPopupMenuItem<ThemeMode>(
                  value: modo,
                  checked: modo == modoActual,
                  child: Row(
                    children: <Widget>[
                      Icon(iconoModoTema(modo)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(l.temaOpcion(etiquetaModoTema(modo, l))),
                      ),
                    ],
                  ),
                ),
            ];
          },
        );
      },
    );
  }
}
