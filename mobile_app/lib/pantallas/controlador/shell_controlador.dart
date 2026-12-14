import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../widgets/navegacion_adaptable.dart';
import '../pantalla_perfil.dart';
import 'pantalla_inicio_controlador.dart';
import 'pantalla_novedades.dart';

/// Navegación del controlador: Verificar, Novedades y Perfil.
class ShellControlador extends ConsumerWidget {
  const ShellControlador({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return NavegacionAdaptable(
      indice: ref.watch(pestanaControladorProvider),
      alSeleccionar: ref.read(pestanaControladorProvider.notifier).ir,
      destinos: const <DestinoNavegacion>[
        DestinoNavegacion(
          etiqueta: 'Verificar',
          icono: Icons.contactless_outlined,
          iconoSeleccionado: Icons.contactless,
          pagina: PantallaInicioControlador(),
        ),
        DestinoNavegacion(
          etiqueta: 'Novedades',
          icono: Icons.assignment_outlined,
          iconoSeleccionado: Icons.assignment,
          pagina: PantallaNovedades(),
        ),
        DestinoNavegacion(
          etiqueta: 'Perfil',
          icono: Icons.person_outline,
          iconoSeleccionado: Icons.person,
          pagina: PantallaPerfil(enPestana: true),
        ),
      ],
    );
  }
}
