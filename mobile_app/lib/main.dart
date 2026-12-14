import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'datos/demo/servicios_demo.dart';
import 'datos/demo/servidor_demo.dart';
import 'estado/proveedores.dart';
import 'idioma/notificador_idioma.dart';
import 'l10n/app_localizations.dart';
import 'pantallas/pantalla_puerta.dart';
import 'servicios/almacen_sesion.dart';
import 'tema/notificador_tema.dart';
import 'tema/tema_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15/16 aplica edge-to-edge por defecto; lo declaramos explícito:
  // las cabeceras de color dibujan bajo la barra de estado.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  runApp(const RaizSimert());
}

/// Raíz con el `ProviderScope`: el real (API REST) o el del modo
/// demostración (servidor en memoria). Al cambiar de modo se descarta todo
/// el estado para no mezclar datos de uno y otro.
class RaizSimert extends StatefulWidget {
  const RaizSimert({super.key});

  @override
  State<RaizSimert> createState() => _RaizSimertState();
}

class _RaizSimertState extends State<RaizSimert> {
  ServidorDemo? _servidor;

  @override
  void initState() {
    super.initState();
    notificadorModoDemo.addListener(_alCambiarModo);
    _prepararServidor();
  }

  @override
  void dispose() {
    notificadorModoDemo.removeListener(_alCambiarModo);
    super.dispose();
  }

  void _prepararServidor() {
    _servidor = notificadorModoDemo.value ? ServidorDemo() : null;
  }

  void _alCambiarModo() => setState(_prepararServidor);

  @override
  Widget build(BuildContext context) {
    final ServidorDemo? servidor = _servidor;
    // Sin reintentos automáticos: cada pantalla ofrece "Reintentar" y la API
    // ya renueva el token una vez ante un 401.
    if (servidor == null) {
      return ProviderScope(
        key: const ValueKey<String>('simert-api'),
        retry: (intento, error) => null,
        child: const SimertApp(),
      );
    }
    return ProviderScope(
      key: ValueKey<ServidorDemo>(servidor),
      retry: (intento, error) => null,
      overrides: [
        modoDemoProvider.overrideWithValue(true),
        dioProvider.overrideWithValue(servidor.crearDio()),
        almacenSesionProvider.overrideWithValue(AlmacenSesionMemoria()),
        lectorNfcProvider.overrideWithValue(LectorNfcDemo(servidor)),
        ubicacionProvider.overrideWithValue(UbicacionDemo()),
        selectorFotoProvider.overrideWithValue(SelectorFotoDemo()),
      ],
      child: const SimertApp(),
    );
  }
}

class SimertApp extends StatelessWidget {
  const SimertApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: notificadorTema,
      builder: (context, modo, _) => ValueListenableBuilder<Locale?>(
        valueListenable: notificadorIdioma,
        builder: (context, idioma, _) => MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitulo,
          debugShowCheckedModeBanner: false,
          theme: temaClaro,
          darkTheme: temaOscuro,
          themeMode: modo,
          // `locale` es null mientras el usuario elija "Idioma del teléfono":
          // entonces la app sigue el idioma del sistema. El
          // español va primero (preferred-supported-locales en l10n.yaml) y es
          // el idioma de respaldo si el teléfono usa uno no soportado.
          locale: idioma,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const PantallaPuerta(),
        ),
      ),
    );
  }
}
