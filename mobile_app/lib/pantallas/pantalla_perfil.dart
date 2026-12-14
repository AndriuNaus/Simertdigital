import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado/proveedores.dart';
import '../modelos/usuario.dart';
import '../tema/notificador_tema.dart';
import '../widgets/vista_asincrona.dart';

/// Datos de la cuenta, tema y cierre de sesión.
class PantallaPerfil extends ConsumerWidget {
  const PantallaPerfil({super.key, this.enPestana = false});

  /// En el controlador es una pestaña; en el conductor, una ruta apilada.
  final bool enPestana;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final Usuario? usuario = ref.watch(usuarioProvider);
    final Widget cuerpo = CuerpoPantalla(
      anchoMaximo: 560,
      children: <Widget>[
        if (usuario != null)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(
                usuario.nombreCompleto,
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${usuario.rol.codigo} · Cédula ${usuario.identificacion}'
                '${usuario.email == null ? '' : '\n${usuario.email}'}',
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('Tema', style: tema.textTheme.titleSmall),
        const SizedBox(height: 8),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: notificadorTema,
          builder: (context, modo, _) => SegmentedButton<ThemeMode>(
            segments: <ButtonSegment<ThemeMode>>[
              for (final ThemeMode m in ThemeMode.values)
                ButtonSegment<ThemeMode>(
                  value: m,
                  icon: Icon(iconoModoTema(m)),
                  label: Text(
                    etiquetaModoTema(m, AppLocalizations.of(context)),
                  ),
                ),
            ],
            selected: <ThemeMode>{modo},
            onSelectionChanged: (s) => notificadorTema.value = s.first,
          ),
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
      ],
    );
    if (enPestana) {
      return cuerpo;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: SafeArea(child: cuerpo),
    );
  }
}
