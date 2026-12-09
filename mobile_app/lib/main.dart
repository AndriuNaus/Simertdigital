import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
          title: 'SIMERT Digital · Loja',
          debugShowCheckedModeBanner: false,
          theme: temaClaro,
          darkTheme: temaOscuro,
          themeMode: modo,
          locale: const Locale('es', 'EC'),
          supportedLocales: const <Locale>[
            Locale('es', 'EC'),
            Locale('es'),
            Locale('en'),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const PantallaPuerta(),
        );
      },
    );
  }
}
