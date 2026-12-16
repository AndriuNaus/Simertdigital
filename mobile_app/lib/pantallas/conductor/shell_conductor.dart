import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../widgets/navegacion_adaptable.dart';
import 'pantalla_inicio_conductor.dart';
import 'pantalla_mi_parqueo.dart';
import 'pantalla_mis_vehiculos.dart';
import 'pantalla_multas.dart';
import 'pantalla_saldo.dart';

/// Navegación del conductor: Inicio, Parqueo, Saldo, Multas y Vehículos.
class ShellConductor extends ConsumerWidget {
  const ShellConductor({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return NavegacionAdaptable(
      indice: ref.watch(pestanaConductorProvider),
      alSeleccionar: ref.read(pestanaConductorProvider.notifier).ir,
      destinos: const <DestinoNavegacion>[
        DestinoNavegacion(
          etiqueta: 'Inicio',
          icono: Icons.home_outlined,
          iconoSeleccionado: Icons.home_rounded,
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
          icono: Icons.credit_card_outlined,
          iconoSeleccionado: Icons.credit_card,
          pagina: PantallaSaldo(),
        ),
        DestinoNavegacion(
          etiqueta: 'Multas',
          icono: Icons.receipt_long_outlined,
          iconoSeleccionado: Icons.receipt_long,
          pagina: PantallaMultas(),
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
