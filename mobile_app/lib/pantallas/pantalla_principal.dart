import 'package:flutter/material.dart';

import '../pantallas/pantalla_conductor.dart';
import '../pantallas/pantalla_controlador.dart';
import '../pantallas/pantalla_inicio.dart';
import '../widgets/selector_tema.dart';

/// Pantalla 1 — Principal (Anderson Bustos).
///
/// Navegación adaptable: `NavigationBar` inferior en compacto (< 600 dp) y
/// `NavigationRail` lateral desde 600 dp.
class PantallaPrincipal extends StatefulWidget {
  const PantallaPrincipal({super.key});

  @override
  State<PantallaPrincipal> createState() => _PantallaPrincipalState();
}

class _PantallaPrincipalState extends State<PantallaPrincipal> {
  int _indice = 0;

  /// GlobalKey del IndexedStack.
  ///
  /// Al cruzar el umbral de 600 dp el IndexedStack cambia de padre (de la
  /// rama compacta a la rama con riel). Sin esta key Flutter recrearía el
  /// Element y las pestañas perderían scroll, búsqueda y selección; con la
  /// key el Element se reutiliza (reparenting) y el estado sobrevive a la
  /// rotación o al cambio de tamaño de ventana.
  final GlobalKey _clavePilaPestanas =
      GlobalKey(debugLabel: 'pila-pestanas-simert');

  void _seleccionarPestana(int indice) {
    if (indice == _indice) {
      return;
    }
    setState(() => _indice = indice);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    // Se usa MediaQuery.sizeOf(context) y no MediaQuery.of(context):
    // sizeOf solo reconstruye cuando cambia el tamaño (rotación o resize),
    // mientras que of también lo haría al abrir el teclado, cambiar el brillo
    // o el textScaler. El umbral de 600 dp es la frontera "compact -> medium"
    // de las window size classes de Material 3: por debajo conviene la
    // NavigationBar inferior; desde 600 dp hay ancho para un riel lateral.
    final double anchoVentana = MediaQuery.sizeOf(context).width;
    final bool esCompacto = anchoVentana < 600;
    final bool rielExtendido = anchoVentana >= 1000;

    final Widget pilaPestanas = IndexedStack(
      key: _clavePilaPestanas,
      index: _indice,
      children: <Widget>[
        PantallaInicio(
          onIrAConductor: () => _seleccionarPestana(1),
          onIrAControlador: () => _seleccionarPestana(2),
        ),
        const PantallaConductor(),
        const PantallaControlador(),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(Icons.local_parking, color: esquema.primary),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'SIMERT Digital',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: const <Widget>[
          SelectorTema(),
          SizedBox(width: 8),
        ],
      ),
      // SafeArea: Android 15/16 dibuja de borde a borde; el contenido respeta
      // barra de estado, navegación y recortes (notch).
      body: SafeArea(
        child: esCompacto
            ? pilaPestanas
            : Row(
                children: <Widget>[
                  NavigationRail(
                    selectedIndex: _indice,
                    onDestinationSelected: _seleccionarPestana,
                    extended: rielExtendido,
                    labelType: rielExtendido
                        ? NavigationRailLabelType.none
                        : NavigationRailLabelType.all,
                    leading: Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 16),
                      child: Icon(
                        Icons.directions_bus_filled_outlined,
                        color: esquema.primary,
                      ),
                    ),
                    destinations: const <NavigationRailDestination>[
                      NavigationRailDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        selectedIcon: Icon(Icons.dashboard),
                        label: Text('Inicio'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.directions_car_outlined),
                        selectedIcon: Icon(Icons.directions_car),
                        label: Text('Conductor'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.verified_user_outlined),
                        selectedIcon: Icon(Icons.verified_user),
                        label: Text('Controlador'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: pilaPestanas),
                ],
              ),
      ),
      bottomNavigationBar: esCompacto
          ? NavigationBar(
              selectedIndex: _indice,
              onDestinationSelected: _seleccionarPestana,
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Inicio',
                ),
                NavigationDestination(
                  icon: Icon(Icons.directions_car_outlined),
                  selectedIcon: Icon(Icons.directions_car),
                  label: 'Conductor',
                ),
                NavigationDestination(
                  icon: Icon(Icons.verified_user_outlined),
                  selectedIcon: Icon(Icons.verified_user),
                  label: 'Controlador',
                ),
              ],
            )
          : null,
    );
  }
}
