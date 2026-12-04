import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado/proveedores.dart';
import '../modelos/usuario.dart';
import 'auth/pantalla_login.dart';
import 'conductor/shell_conductor.dart';
import 'controlador/shell_controlador.dart';

/// Raíz de la app: login si no hay sesión y, con sesión, la navegación del
/// rol que devolvió el servidor (`usuario.rol`).
class PantallaPuerta extends ConsumerWidget {
  const PantallaPuerta({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Si la sesión termina (logout o refresh rechazado), se cierran las rutas
    // apiladas para no dejar datos del usuario anterior a la vista.
    ref.listen<Usuario?>(usuarioProvider, (anterior, actual) {
      if (anterior != null && actual == null) {
        Navigator.of(context).popUntil((ruta) => ruta.isFirst);
      }
    });

    return switch (ref.watch(sesionProvider)) {
      AsyncData(:final value) when value == null => const PantallaLogin(),
      AsyncData(:final value) => switch (value!.usuario.rol) {
        Rol.conductor => const ShellConductor(),
        Rol.controlador => const ShellControlador(),
        _ => const _RolNoSoportado(),
      },
      AsyncError() => const PantallaLogin(),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _RolNoSoportado extends ConsumerWidget {
  const _RolNoSoportado();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Esta cuenta es de administración. La app móvil es para '
                'conductores y controladores.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    ref.read(sesionProvider.notifier).cerrarSesion(),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
