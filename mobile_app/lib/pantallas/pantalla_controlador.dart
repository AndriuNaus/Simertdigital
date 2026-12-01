import 'package:flutter/material.dart';

import '../datos/datos_demo.dart';
import '../modelos/estado_simert.dart';
import '../modelos/vehiculo.dart';
import '../tema/tema_app.dart';
import '../util/formato.dart';
import '../widgets/encabezado_seccion.dart';
import '../widgets/insignia_estado.dart';

/// Pantalla 3 — Controlador / Fiscalización (Carlo Carrión).
///
/// RF-04: lectura NFC del parabrisas o búsqueda manual por placa. En 840 dp
/// (Material 3 *expanded*) pasa de lista simple a maestro-detalle.
class PantallaControlador extends StatefulWidget {
  const PantallaControlador({super.key});

  @override
  State<PantallaControlador> createState() => _PantallaControladorState();
}

class _PantallaControladorState extends State<PantallaControlador> {
  final TextEditingController _controladorBusqueda = TextEditingController();
  late final List<VehiculoFiscalizado> _vehiculos;
  String _consulta = '';
  String? _placaSeleccionada;
  int _lecturasNfc = 0;

  @override
  void initState() {
    super.initState();
    _vehiculos = vehiculosFiscalizadosDemo(DateTime.now());
    _placaSeleccionada = _vehiculos.first.placa;
  }

  @override
  void dispose() {
    _controladorBusqueda.dispose();
    super.dispose();
  }

  List<VehiculoFiscalizado> get _filtrados {
    final String consulta = _consulta.trim().toLowerCase();
    if (consulta.isEmpty) {
      return _vehiculos;
    }
    return _vehiculos.where((vehiculo) {
      return vehiculo.placa.toLowerCase().contains(consulta) ||
          vehiculo.nfcUid.toLowerCase().contains(consulta) ||
          vehiculo.propietario.toLowerCase().contains(consulta);
    }).toList(growable: false);
  }

  VehiculoFiscalizado? get _seleccionado {
    for (final vehiculo in _vehiculos) {
      if (vehiculo.placa == _placaSeleccionada) {
        return vehiculo;
      }
    }
    return null;
  }

  void _cambiarConsulta(String valor) {
    setState(() => _consulta = valor);
  }

  void _limpiarBusqueda() {
    _controladorBusqueda.clear();
    setState(() => _consulta = '');
  }

  void _seleccionar(VehiculoFiscalizado vehiculo, {required bool abrirHoja}) {
    setState(() => _placaSeleccionada = vehiculo.placa);
    if (abrirHoja) {
      _abrirDetalle(vehiculo);
    }
  }

  void _simularLecturaNfc(BuildContext context) {
    // Simula acercar el teléfono al sticker del parabrisas.
    final VehiculoFiscalizado vehiculo =
        _vehiculos[(_lecturasNfc + 2) % _vehiculos.length];
    _lecturasNfc++;
    setState(() {
      _consulta = '';
      _controladorBusqueda.clear();
      _placaSeleccionada = vehiculo.placa;
    });
    if (MediaQuery.sizeOf(context).width < 840) {
      _abrirDetalle(vehiculo);
    }
  }

  void _abrirDetalle(VehiculoFiscalizado vehiculo) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        return _DetalleVehiculo(vehiculo: vehiculo);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<VehiculoFiscalizado> filtrados = _filtrados;
    final VehiculoFiscalizado? seleccionado = _seleccionado;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, restricciones) {
          // 840 dp es la frontera "medium -> expanded" de Material 3. Debajo,
          // un maestro-detalle dejaría el detalle con < 400 dp y el texto al
          // 200 % se recortaría; por eso se usa lista simple. Desde 840 dp
          // sobran ~440 dp para el panel de detalle y ambos paneles conviven
          // sin scroll horizontal. La selección vive en el State, así que se
          // conserva al girar o al cruzar el umbral.
          final bool maestroDetalle = restricciones.maxWidth >= 840;

          return maestroDetalle
              ? _vistaMaestroDetalle(context, filtrados, seleccionado)
              : _vistaCompacta(context, filtrados, seleccionado);
        },
      ),
    );
  }

  Widget _vistaCompacta(
    BuildContext context,
    List<VehiculoFiscalizado> filtrados,
    VehiculoFiscalizado? seleccionado,
  ) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          sliver: SliverToBoxAdapter(
            child: EncabezadoSeccion(
              titulo: 'Fiscalización',
              subtitulo:
                  'Controlador municipal · RF-04: lectura NFC o búsqueda '
                  'manual por placa',
              icono: Icons.verified_user_outlined,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: _CampoBusqueda(
              controlador: _controladorBusqueda,
              consulta: _consulta,
              onChanged: _cambiarConsulta,
              onLimpiar: _limpiarBusqueda,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _simularLecturaNfc(context),
                icon: const Icon(Icons.nfc),
                label: const Text('Leer sticker NFC'),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverToBoxAdapter(
            child: _ResumenEstados(vehiculos: filtrados),
          ),
        ),
        if (seleccionado != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: _TarjetaSeleccion(
                vehiculo: seleccionado,
                onVerDetalle: () => _abrirDetalle(seleccionado),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          sliver: SliverToBoxAdapter(
            child: Text(
              '${filtrados.length} vehículos fiscalizados',
              softWrap: true,
              style: tema.textTheme.labelMedium?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
          ),
        ),
        if (filtrados.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _MensajeVacio(
              titulo: 'Sin resultados',
              mensaje: 'Prueba con otra placa o lee el sticker NFC.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
            sliver: SliverList.separated(
              itemCount: filtrados.length,
              itemBuilder: (context, indice) {
                final VehiculoFiscalizado vehiculo = filtrados[indice];
                return _TileVehiculo(
                  vehiculo: vehiculo,
                  seleccionado: vehiculo.placa == _placaSeleccionada,
                  onTap: () => _seleccionar(vehiculo, abrirHoja: true),
                );
              },
              separatorBuilder: (context, indice) =>
                  const SizedBox(height: 8),
            ),
          ),
      ],
    );
  }

  Widget _vistaMaestroDetalle(
    BuildContext context,
    List<VehiculoFiscalizado> filtrados,
    VehiculoFiscalizado? seleccionado,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          EncabezadoSeccion(
            titulo: 'Fiscalización',
            subtitulo:
                'Controlador municipal · vista maestro-detalle desde 840 dp',
            icono: Icons.verified_user_outlined,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  width: 380,
                  child: Card(
                    child: _PanelLista(
                      controlador: _controladorBusqueda,
                      consulta: _consulta,
                      onChanged: _cambiarConsulta,
                      onLimpiar: _limpiarBusqueda,
                      onLeerNfc: () => _simularLecturaNfc(context),
                      vehiculos: filtrados,
                      placaSeleccionada: _placaSeleccionada,
                      onSeleccionar: (vehiculo) =>
                          _seleccionar(vehiculo, abrirHoja: false),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Card(
                    child: _DetalleVehiculo(vehiculo: seleccionado),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelLista extends StatelessWidget {
  const _PanelLista({
    required this.controlador,
    required this.consulta,
    required this.onChanged,
    required this.onLimpiar,
    required this.onLeerNfc,
    required this.vehiculos,
    required this.placaSeleccionada,
    required this.onSeleccionar,
  });

  final TextEditingController controlador;
  final String consulta;
  final ValueChanged<String> onChanged;
  final VoidCallback onLimpiar;
  final VoidCallback onLeerNfc;
  final List<VehiculoFiscalizado> vehiculos;
  final String? placaSeleccionada;
  final ValueChanged<VehiculoFiscalizado> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverToBoxAdapter(
            child: _CampoBusqueda(
              controlador: controlador,
              consulta: consulta,
              onChanged: onChanged,
              onLimpiar: onLimpiar,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: onLeerNfc,
                icon: const Icon(Icons.nfc),
                label: const Text('Leer sticker NFC'),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: _ResumenEstados(vehiculos: vehiculos),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          sliver: SliverToBoxAdapter(
            child: Text(
              '${vehiculos.length} vehículos',
              softWrap: true,
              style: tema.textTheme.labelMedium?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
          ),
        ),
        if (vehiculos.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _MensajeVacio(
              titulo: 'Sin resultados',
              mensaje: 'Prueba con otra placa o lee el sticker NFC.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            sliver: SliverList.separated(
              itemCount: vehiculos.length,
              itemBuilder: (context, indice) {
                final VehiculoFiscalizado vehiculo = vehiculos[indice];
                return _TileVehiculo(
                  vehiculo: vehiculo,
                  seleccionado: vehiculo.placa == placaSeleccionada,
                  onTap: () => onSeleccionar(vehiculo),
                );
              },
              separatorBuilder: (context, indice) =>
                  const SizedBox(height: 8),
            ),
          ),
      ],
    );
  }
}

class _CampoBusqueda extends StatelessWidget {
  const _CampoBusqueda({
    required this.controlador,
    required this.consulta,
    required this.onChanged,
    required this.onLimpiar,
  });

  final TextEditingController controlador;
  final String consulta;
  final ValueChanged<String> onChanged;
  final VoidCallback onLimpiar;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controlador,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: 'Buscar por placa o NFC',
        hintText: 'PBX-1234 o 04:A2:7B…',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: consulta.isEmpty
            ? null
            : IconButton(
                onPressed: onLimpiar,
                tooltip: 'Limpiar búsqueda',
                icon: const Icon(Icons.close),
              ),
      ),
    );
  }
}

class _ResumenEstados extends StatelessWidget {
  const _ResumenEstados({required this.vehiculos});

  final List<VehiculoFiscalizado> vehiculos;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertEstadoColors colores =
        tema.extension<SimertEstadoColors>()!;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final EstadoSimert estado in EstadoSimert.values)
          _ConteoEstado(
            estado: estado,
            total: vehiculos
                .where((vehiculo) => vehiculo.estado == estado)
                .length,
            colores: colores,
            textos: tema.textTheme,
          ),
      ],
    );
  }
}

class _ConteoEstado extends StatelessWidget {
  const _ConteoEstado({
    required this.estado,
    required this.total,
    required this.colores,
    required this.textos,
  });

  final EstadoSimert estado;
  final int total;
  final SimertEstadoColors colores;
  final TextTheme textos;

  @override
  Widget build(BuildContext context) {
    final ({Color fondo, Color texto}) par = colores.coloresPara(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: par.fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: par.texto.withValues(alpha: 0.35)),
      ),
      child: Text(
        '${estado.etiqueta} · $total',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textos.labelSmall?.copyWith(
          color: par.texto,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _TileVehiculo extends StatelessWidget {
  const _TileVehiculo({
    required this.vehiculo,
    required this.seleccionado,
    required this.onTap,
  });

  final VehiculoFiscalizado vehiculo;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;

    return Material(
      color: seleccionado
          ? esquema.secondaryContainer
          : esquema.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vehiculo.placa,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textos.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${vehiculo.marcaModelo} · ${vehiculo.propietario}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textos.bodySmall?.copyWith(
                        color: esquema.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InsigniaEstado(estado: vehiculo.estado, densa: true),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: esquema.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _TarjetaSeleccion extends StatelessWidget {
  const _TarjetaSeleccion({
    required this.vehiculo,
    required this.onVerDetalle,
  });

  final VehiculoFiscalizado vehiculo;
  final VoidCallback onVerDetalle;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Vehículo seleccionado',
                        softWrap: true,
                        style: textos.labelMedium?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        vehiculo.placa,
                        softWrap: true,
                        style: textos.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      Text(
                        vehiculo.estado.descripcion,
                        softWrap: true,
                        style: textos.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InsigniaEstado(estado: vehiculo.estado),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onVerDetalle,
                icon: const Icon(Icons.open_in_new),
                label: const Text('Ver detalle'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetalleVehiculo extends StatelessWidget {
  const _DetalleVehiculo({required this.vehiculo});

  final VehiculoFiscalizado? vehiculo;

  @override
  Widget build(BuildContext context) {
    final VehiculoFiscalizado? vehiculoActual = vehiculo;
    final Widget contenido = vehiculoActual == null
        ? const _MensajeVacio(
            titulo: 'Selecciona un vehículo',
            mensaje:
                'Elige una fila de la lista o lee el sticker NFC del '
                'parabrisas para consultar el estado.',
          )
        : _ContenidoDetalle(vehiculo: vehiculoActual);

    // Siempre desplazable: sirve tanto al panel lateral como a la hoja modal
    // (isScrollControlled), donde el teclado y el textScaler 2.0 necesitan
    // scroll para no recortar contenido.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: contenido,
    );
  }
}

class _ContenidoDetalle extends StatelessWidget {
  const _ContenidoDetalle({required this.vehiculo});

  final VehiculoFiscalizado vehiculo;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;
    final SimertEstadoColors colores =
        tema.extension<SimertEstadoColors>()!;
    final ({Color fondo, Color texto}) par =
        colores.coloresPara(vehiculo.estado);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(
              radius: 24,
              backgroundColor: esquema.primaryContainer,
              foregroundColor: esquema.onPrimaryContainer,
              child: const Icon(Icons.directions_car_filled_outlined),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    vehiculo.placa,
                    softWrap: true,
                    style: textos.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    '${vehiculo.marcaModelo} · ${vehiculo.color}',
                    softWrap: true,
                    style: textos.bodyMedium?.copyWith(
                      color: esquema.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            InsigniaEstado(estado: vehiculo.estado),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: par.fondo,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(_iconoEstado(vehiculo.estado), color: par.texto),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  vehiculo.estado.descripcion,
                  softWrap: true,
                  style: textos.bodyMedium?.copyWith(
                    color: par.texto,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Datos del vehículo',
          style: textos.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 24,
          runSpacing: 14,
          children: <Widget>[
            _DatoDetalle(etiqueta: 'Propietario', valor: vehiculo.propietario),
            _DatoDetalle(etiqueta: 'NFC', valor: vehiculo.nfcUid),
            _DatoDetalle(etiqueta: 'Tramo', valor: vehiculo.tramo),
            _DatoDetalle(etiqueta: 'Zona', valor: vehiculo.zona),
            _DatoDetalle(
              etiqueta: 'Permanencia',
              valor: formatoDuracion(vehiculo.permanencia),
            ),
            _DatoDetalle(
              etiqueta: 'Deuda',
              valor: formatoMoneda(vehiculo.deuda),
            ),
            _DatoDetalle(
              etiqueta: 'Última lectura',
              valor: formatoHora(vehiculo.ultimaLectura),
            ),
          ],
        ),
        if (vehiculo.estado == EstadoSimert.enGracia ||
            vehiculo.estado == EstadoSimert.vencido) ...<Widget>[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: par.fondo,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.gavel_outlined, color: par.texto),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    vehiculo.estado == EstadoSimert.vencido
                        ? 'Infracción: 16–30 min = \$3; 31–60 min = \$5 + cepo; '
                            '61–120 min = \$10 + cepo; > 121 min = \$40 + grúa.'
                        : 'Dentro de los 15 minutos de gracia de la '
                            'Ordenanza 050-2022. Aún no se marca infracción.',
                    softWrap: true,
                    style: textos.bodySmall?.copyWith(
                      color: par.texto,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => _mostrarMensaje(
            context,
            'Fiscalización registrada para ${vehiculo.placa}.',
          ),
          icon: const Icon(Icons.fact_check_outlined),
          label: const Text('Registrar fiscalización'),
        ),
      ],
    );
  }

  IconData _iconoEstado(EstadoSimert estado) {
    return switch (estado) {
      EstadoSimert.activo => Icons.check_circle_outline,
      EstadoSimert.enGracia => Icons.hourglass_bottom,
      EstadoSimert.vencido => Icons.warning_amber_outlined,
      EstadoSimert.sinSesion => Icons.remove_circle_outline,
    };
  }
}

class _DatoDetalle extends StatelessWidget {
  const _DatoDetalle({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          etiqueta,
          softWrap: true,
          style: tema.textTheme.labelSmall?.copyWith(
            color: esquema.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          softWrap: true,
          style: tema.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MensajeVacio extends StatelessWidget {
  const _MensajeVacio({required this.titulo, required this.mensaje});

  final String titulo;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.search_off_outlined,
              size: 40,
              color: esquema.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              titulo,
              textAlign: TextAlign.center,
              softWrap: true,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              softWrap: true,
              style: tema.textTheme.bodySmall?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _mostrarMensaje(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensaje)));
}
