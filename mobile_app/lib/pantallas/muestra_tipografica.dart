import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Muestra cada peso declarado de la fuente del tema. Si una negrita fuera
/// simulada, 800 y 900 se verían iguales a 700 con el trazo engrosado.
class MuestraTipografica extends StatelessWidget {
  const MuestraTipografica({super.key});

  static const List<FontWeight> _pesos = <FontWeight>[
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
    FontWeight.w800,
    FontWeight.w900,
  ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final ThemeData tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.muestraTitulo)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          for (final FontWeight peso in _pesos) ...<Widget>[
            Text(
              l.muestraPeso(peso.value),
              style: tema.textTheme.labelMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              l.muestraFrase,
              style: tema.textTheme.headlineSmall?.copyWith(fontWeight: peso),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
