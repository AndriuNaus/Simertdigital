import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/app_localizations.dart';
import 'pantallas/pantalla_puerta.dart';
import 'tema/notificador_tema.dart';
import 'tema/tema_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15/16 aplica edge-to-edge por defecto; lo declaramos explícito
  // para que las SafeArea de las pantallas sean la única fuente de padding.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  // Sin reintentos automáticos: cada pantalla ofrece "Reintentar" y la API
  // ya renueva el token una vez ante un 401.
  runApp(
    ProviderScope(retry: (intento, error) => null, child: const SimertApp()),
  );
}

class SimertApp extends StatelessWidget {
  const SimertApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: notificadorTema,
      builder: (context, modo, _) {
        return MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitulo,
          debugShowCheckedModeBanner: false,
          theme: temaClaro,
          darkTheme: temaOscuro,
          themeMode: modo,
          // Sin `locale` fijo: la app sigue el idioma del teléfono (o el
          // idioma por app de Android 13+). Español primero: es el de respaldo.
          supportedLocales: const <Locale>[Locale('es'), Locale('en')],
          // Delegados generados (textos del ARB) + Material, Cupertino y Widgets.
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const PantallaPuerta(),
        );
      },
    );
  }
}
