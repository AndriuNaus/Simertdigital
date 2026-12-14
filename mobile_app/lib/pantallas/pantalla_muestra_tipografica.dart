import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Muestra tipográfica (GPE S7): cada estilo del `textTheme` en peso 400 y
/// 700. Sirve para comprobar que la negrita es la real de `Lato-Bold.ttf`
/// (trazos distintos) y no una negrita simulada por el motor.
class PantallaMuestraTipografica extends StatelessWidget {
  const PantallaMuestraTipografica({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    // Los nombres de estilo son identificadores de Material, no textos de UI.
    final Map<String, TextStyle?> estilos = <String, TextStyle?>{
      'displaySmall': t.displaySmall,
      'headlineSmall': t.headlineSmall,
      'titleLarge': t.titleLarge,
      'titleMedium': t.titleMedium,
      'bodyLarge': t.bodyLarge,
      'bodyMedium': t.bodyMedium,
      'labelLarge': t.labelLarge,
      'bodySmall': t.bodySmall,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l.loginMuestraTipografica)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            for (final MapEntry<String, TextStyle?> e in estilos.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${e.key} · ${e.value?.fontFamily} '
                      '${e.value?.fontSize?.toStringAsFixed(0)}',
                      style: t.labelSmall,
                    ),
                    Text(
                      '${l.muestraRegular}: ${l.muestraTexto}',
                      style: e.value?.copyWith(fontWeight: FontWeight.w400),
                    ),
                    Text(
                      '${l.muestraNegrita}: ${l.muestraTexto}',
                      style: e.value?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${l.muestraNegrita}: ${l.muestraTexto}',
                      style: e.value?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
