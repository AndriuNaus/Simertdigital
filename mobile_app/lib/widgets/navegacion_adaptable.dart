import 'package:flutter/material.dart';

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
/// El `IndexedStack` lleva una `GlobalKey` para que, al cruzar el umbral,
/// el Element se reutilice (reparenting) y las pestañas conserven scroll,
/// búsquedas y formularios.
class NavegacionAdaptable extends StatefulWidget {
  const NavegacionAdaptable({
    super.key,
    required this.titulo,
    required this.destinos,
    required this.indice,
    required this.alSeleccionar,
    this.acciones = const <Widget>[],
  });

  final String titulo;
  final List<DestinoNavegacion> destinos;
  final int indice;
  final ValueChanged<int> alSeleccionar;
  final List<Widget> acciones;

  @override
  State<NavegacionAdaptable> createState() => _NavegacionAdaptableState();
}

class _NavegacionAdaptableState extends State<NavegacionAdaptable> {
  final GlobalKey _clavePila = GlobalKey(debugLabel: 'pila-pestanas-simert');

  @override
  Widget build(BuildContext context) {
    final ColorScheme esquema = Theme.of(context).colorScheme;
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
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(Icons.local_parking, color: esquema.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                widget.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[...widget.acciones, const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: esCompacto
            ? pila
            : Row(
                children: <Widget>[
                  // Con letra al 200 % y poca altura (horizontal) el riel
                  // puede no caber: se hace desplazable sin perder el alto.
                  LayoutBuilder(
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
                  const VerticalDivider(width: 1),
                  Expanded(child: pila),
                ],
              ),
      ),
      bottomNavigationBar: esCompacto
          ? NavigationBar(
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
            )
          : null,
    );
  }
}
