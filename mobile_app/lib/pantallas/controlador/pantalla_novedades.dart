import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/json.dart';
import '../../util/formato.dart';
import '../../widgets/vista_asincrona.dart';

/// Novedades (infracciones) registradas por el controlador
/// (`GET /fiscalizacion/infracciones`).
class PantallaNovedades extends ConsumerWidget {
  const PantallaNovedades({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final AsyncValue<Pagina<Infraccion>> infracciones = ref.watch(
      infraccionesProvider,
    );
    return CuerpoPantalla(
      alRefrescar: () async {
        ref.invalidate(infraccionesProvider);
        await esperarSinError(ref.read(infraccionesProvider.future));
      },
      children: <Widget>[
        Text(
          'Novedades registradas',
          style: tema.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        VistaAsincrona<Pagina<Infraccion>>(
          valor: infracciones,
          alReintentar: () => ref.invalidate(infraccionesProvider),
          datos: (pagina) => pagina.items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Aún no registras novedades.'),
                )
              : Card(
                  child: Column(
                    children: <Widget>[
                      for (int i = 0; i < pagina.items.length; i++) ...<Widget>[
                        if (i > 0) const Divider(),
                        _FilaInfraccion(infraccion: pagina.items[i]),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _FilaInfraccion extends StatelessWidget {
  const _FilaInfraccion({required this.infraccion});

  final Infraccion infraccion;

  @override
  Widget build(BuildContext context) {
    final String medidas = <String>[
      if (infraccion.cepo) 'cepo',
      if (infraccion.grua) 'grúa',
    ].join(' + ');
    return ListTile(
      leading: Icon(
        infraccion.evidenciaUrl != null
            ? Icons.photo_camera_outlined
            : Icons.assignment_late_outlined,
      ),
      title: Text(
        '${infraccion.placa} · ${formatoMoneda(infraccion.montoCentavos)}'
        '${medidas.isEmpty ? '' : ' + $medidas'}',
      ),
      subtitle: Text(
        '${infraccion.minutosExcedidos} min excedidos · '
        '${formatoFechaCorta(infraccion.creadaEn, ahora: DateTime.now())}'
        '${infraccion.observacion == null ? '' : '\n${infraccion.observacion}'}',
      ),
      trailing: Text(infraccion.estado),
    );
  }
}
