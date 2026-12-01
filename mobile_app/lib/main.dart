import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'pantallas/pantalla_principal.dart';
import 'tema/notificador_tema.dart';
import 'tema/tema_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15/16 aplica edge-to-edge por defecto; lo declaramos explícito
  // para que las SafeArea de las pantallas sean la única fuente de padding.
  // En web/escritorio no existen barras de sistema que configurar.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  runApp(const SimertApp());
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
          home: const PantallaPrincipal(),
        );
      },
    );
  }
}
