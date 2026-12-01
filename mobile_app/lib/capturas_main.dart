import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'pantallas/pantalla_conductor.dart';
import 'pantallas/pantalla_controlador.dart';
import 'pantallas/pantalla_principal.dart';
import 'tema/notificador_tema.dart';
import 'tema/tema_app.dart';
import 'widgets/selector_tema.dart';

/// Punto de entrada SOLO para generar las capturas del informe GPE S6.
///
/// No forma parte de la app que se distribuye: permite abrir una pantalla
/// concreta, con un tema y una escala de texto fijos, mediante parámetros de
/// URL, para tomar capturas reproducibles con un navegador en modo headless.
///
/// Ejemplo:
/// `index.html?pantalla=conductor&tema=oscuro&escala=2`
///
/// Compilar con:
/// `flutter build web --target lib/capturas_main.dart --release`
void main() {
  final Map<String, String> consulta = Uri.base.queryParameters;
  final String tema = consulta['tema'] ?? 'claro';
  // Mantiene coherente el icono del selector de la AppBar con el tema
  // forzado para la captura.
  notificadorTema.value = tema == 'oscuro' ? ThemeMode.dark : ThemeMode.light;
  runApp(
    AppCapturas(
      pantalla: consulta['pantalla'] ?? 'principal',
      tema: tema,
      escala: double.tryParse(consulta['escala'] ?? '1') ?? 1,
    ),
  );
}

class AppCapturas extends StatelessWidget {
  const AppCapturas({
    required this.pantalla,
    required this.tema,
    required this.escala,
    super.key,
  });

  final String pantalla;
  final String tema;
  final double escala;

  @override
  Widget build(BuildContext context) {
    final ThemeData temaApp = tema == 'oscuro' ? temaOscuro : temaClaro;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SIMERT Digital · capturas',
      theme: temaApp,
      locale: const Locale('es', 'EC'),
      supportedLocales: const <Locale>[Locale('es', 'EC')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final MediaQueryData datos = MediaQuery.of(context);
        return MediaQuery(
          data: datos.copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        );
      },
      home: _pantallaSolicitada(),
    );
  }

  Widget _pantallaSolicitada() {
    if (pantalla == 'conductor') {
      return const _Marco(titulo: 'Conductor', cuerpo: PantallaConductor());
    }
    if (pantalla == 'controlador') {
      return const _Marco(titulo: 'Controlador', cuerpo: PantallaControlador());
    }
    return const PantallaPrincipal();
  }
}

/// Reproduce el `Scaffold` + `AppBar` de la app real para las pantallas que
/// normalmente viven dentro de la pestaña (Conductor y Controlador).
class _Marco extends StatelessWidget {
  const _Marco({required this.titulo, required this.cuerpo});

  final String titulo;
  final Widget cuerpo;

  @override
  Widget build(BuildContext context) {
    final ColorScheme esquema = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(Icons.local_parking, color: esquema.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'SIMERT Digital · $titulo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: const <Widget>[SelectorTema(), SizedBox(width: 8)],
      ),
      body: SafeArea(child: cuerpo),
    );
  }
}
