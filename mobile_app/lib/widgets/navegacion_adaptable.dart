import 'package:flutter/material.dart';

import '../tema/tema_app.dart';

/// Destino de la navegación principal de un rol.
class DestinoNavegacion {
  const DestinoNavegacion({
    required this.etiqueta,
    required this.icono,
    required this.iconoSeleccionado,
    required this.pagina,
  });

  final String etiqueta;
  final IconData icono;
  final IconData iconoSeleccionado;
  final Widget pagina;
}

/// Navegación adaptable heredada de la Pantalla Principal (GPE S6):
/// `NavigationBar` inferior en compacto (< 600 dp) y `NavigationRail`
/// lateral desde 600 dp (extendido desde 1000 dp).
///
/// No hay `AppBar`: cada pestaña dibuja su propia cabecera de color, como en
/// el diseño. El `IndexedStack` lleva una `GlobalKey` para que, al cruzar el
/// umbral, las pestañas conserven scroll, búsquedas y formularios.
class NavegacionAdaptable extends StatefulWidget {
  const NavegacionAdaptable({
    super.key,
    required this.destinos,
    required this.indice,
    required this.alSeleccionar,
  });

  final List<DestinoNavegacion> destinos;
  final int indice;
  final ValueChanged<int> alSeleccionar;

  @override
  State<NavegacionAdaptable> createState() => _NavegacionAdaptableState();
}

class _NavegacionAdaptableState extends State<NavegacionAdaptable> {
  final GlobalKey _clavePila = GlobalKey(debugLabel: 'pila-pestanas-simert');

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    // sizeOf solo reconstruye al cambiar el tamaño (no con el teclado).
    final double ancho = MediaQuery.sizeOf(context).width;
    final bool esCompacto = ancho < 600;
    final bool rielExtendido = ancho >= 1000;

    final Widget pila = IndexedStack(
      key: _clavePila,
      index: widget.indice,
      children: <Widget>[
        for (final DestinoNavegacion destino in widget.destinos) destino.pagina,
      ],
    );

    return Scaffold(
      body: esCompacto
          ? pila
          : Row(
              children: <Widget>[
                // Con letra al 200 % y poca altura (horizontal) el riel
                // puede no caber: se hace desplazable sin perder el alto.
                SafeArea(
                  right: false,
                  child: LayoutBuilder(
                    builder: (context, restricciones) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: restricciones.maxHeight,
                        ),
                        child: IntrinsicHeight(
                          child: NavigationRail(
                            selectedIndex: widget.indice,
                            onDestinationSelected: widget.alSeleccionar,
                            extended: rielExtendido,
                            labelType: rielExtendido
                                ? NavigationRailLabelType.none
                                : NavigationRailLabelType.all,
                            destinations: <NavigationRailDestination>[
                              for (final DestinoNavegacion d in widget.destinos)
                                NavigationRailDestination(
                                  icon: Icon(d.icono),
                                  selectedIcon: Icon(d.iconoSeleccionado),
                                  label: Text(d.etiqueta),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                VerticalDivider(width: 1, color: marca.borde),
                Expanded(child: pila),
              ],
            ),
      bottomNavigationBar: esCompacto
          ? DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: marca.borde)),
              ),
              child: NavigationBar(
                selectedIndex: widget.indice,
                onDestinationSelected: widget.alSeleccionar,
                destinations: <NavigationDestination>[
                  for (final DestinoNavegacion d in widget.destinos)
                    NavigationDestination(
                      icon: Icon(d.icono),
                      selectedIcon: Icon(d.iconoSeleccionado),
                      label: d.etiqueta,
                    ),
                ],
              ),
            )
          : null,
    );
  }
}
