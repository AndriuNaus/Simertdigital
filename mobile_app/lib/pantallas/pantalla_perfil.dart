import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado/proveedores.dart';
import '../l10n/app_localizations.dart';
import '../modelos/usuario.dart';
import '../tema/notificador_tema.dart';
import '../tema/tema_app.dart';
import '../widgets/simert_ui.dart';

/// Datos de la cuenta, tema y cierre de sesión.
class PantallaPerfil extends ConsumerWidget {
  const PantallaPerfil({super.key, this.enPestana = false});

  /// En el controlador es una pestaña; en el conductor, una ruta apilada.
  final bool enPestana;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Usuario? usuario = ref.watch(usuarioProvider);
    final bool demo = ref.watch(modoDemoProvider);
    final bool controlador = usuario?.rol == Rol.controlador;

    final Widget cuerpo = LienzoSimert(
      cabeceraFija: !enPestana,
      respetarInferior: !enPestana,
      cabecera: CabeceraSimert(
        titulo: enPestana ? 'Perfil' : 'Mi cuenta',
        color: controlador ? marca.cabeceraControlador : null,
        alVolver: enPestana ? null : () => Navigator.of(context).maybePop(),
      ),
      children: <Widget>[
        if (usuario != null)
          TarjetaSimert(
            child: Row(
              children: <Widget>[
                IconoCuadrado(
                  icono: controlador
                      ? Icons.badge_outlined
                      : Icons.person_outline,
                  tamano: 56,
                  circular: true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        usuario.nombreCompleto,
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${controlador ? 'Controlador municipal' : 'Conductor'}'
                        ' · Cédula ${usuario.identificacion}'
                        '${usuario.email == null ? '' : '\n${usuario.email}'}',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: marca.textoSuave,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (demo) ...<Widget>[
          const SizedBox(height: 12),
          const AvisoSimert(
            icono: Icons.science_outlined,
            child: Text(
              'Estás en modo demostración: servidor, NFC, GPS y cámara '
              'simulados.',
            ),
          ),
        ],
        const SizedBox(height: 20),
        const TituloSeccion(titulo: 'Apariencia', mayusculas: true),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: notificadorTema,
          builder: (context, modo, _) =>
              InterruptorSegmentos<ThemeMode>(
                opciones: <({ThemeMode valor, String etiqueta})>[
                  for (final ThemeMode m in ThemeMode.values)
                    (valor: m, etiqueta: etiquetaModoTema(m, AppLocalizations.of(context))),
                ],
                seleccion: modo,
                alCambiar: (m) => notificadorTema.value = m,
              ),
        ),
        const SizedBox(height: 20),
        const TituloSeccion(titulo: 'Ayuda', mayusculas: true),
        Text(
          'Zona A (Centro): \$0.50/h, máximo 2 h. Zona B: \$0.25/h, máximo '
          '3 h. Tras el vencimiento hay 15 min de gracia; después se aplican '
          'las sanciones de la ordenanza municipal.',
          style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          key: const Key('boton-cerrar-sesion'),
          onPressed: () async {
            await ref.read(sesionProvider.notifier).cerrarSesion();
            if (context.mounted) {
              Navigator.of(context).popUntil((ruta) => ruta.isFirst);
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar sesión'),
        ),
        if (demo) ...<Widget>[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => notificadorModoDemo.value = false,
              child: const Text('Salir del modo demo'),
            ),
          ),
        ],
      ],
    );
    if (enPestana) {
      return cuerpo;
    }
    return Scaffold(body: cuerpo);
  }
}
