import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../widgets/navegacion_adaptable.dart';
import '../../widgets/selector_tema.dart';
import '../pantalla_perfil.dart';
import 'pantalla_inicio_conductor.dart';
import 'pantalla_mi_parqueo.dart';
import 'pantalla_mis_vehiculos.dart';
import 'pantalla_saldo.dart';

/// Navegación del conductor: Inicio, Parqueo, Saldo y Vehículos.
class ShellConductor extends ConsumerWidget {
  const ShellConductor({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return NavegacionAdaptable(
      titulo: 'SIMERT Digital',
      indice: ref.watch(pestanaConductorProvider),
      alSeleccionar: ref.read(pestanaConductorProvider.notifier).ir,
      acciones: <Widget>[
        const SelectorTema(),
        IconButton(
          tooltip: 'Mi cuenta',
          icon: const Icon(Icons.account_circle_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PantallaPerfil()),
          ),
        ),
      ],
      destinos: const <DestinoNavegacion>[
        DestinoNavegacion(
          etiqueta: 'Inicio',
          icono: Icons.home_outlined,
          iconoSeleccionado: Icons.home,
          pagina: PantallaInicioConductor(),
        ),
        DestinoNavegacion(
          etiqueta: 'Parqueo',
          icono: Icons.timer_outlined,
          iconoSeleccionado: Icons.timer,
          pagina: PantallaMiParqueo(),
        ),
        DestinoNavegacion(
          etiqueta: 'Saldo',
          icono: Icons.account_balance_wallet_outlined,
          iconoSeleccionado: Icons.account_balance_wallet,
          pagina: PantallaSaldo(),
        ),
        DestinoNavegacion(
          etiqueta: 'Vehículos',
          icono: Icons.directions_car_outlined,
          iconoSeleccionado: Icons.directions_car,
          pagina: PantallaMisVehiculos(),
        ),
      ],
    );
  }
}
