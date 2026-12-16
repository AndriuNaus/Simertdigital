import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../estado/proveedores.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/json.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';

/// Novedades (infracciones) registradas por el controlador
/// (`GET /fiscalizacion/infracciones`).
class PantallaNovedades extends ConsumerWidget {
  const PantallaNovedades({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SimertMarca marca = context.marca;
    final AsyncValue<Pagina<Infraccion>> infracciones = ref.watch(
      infraccionesProvider,
    );
    return LienzoSimert(
      cabeceraFija: false,
      respetarInferior: false,
      alRefrescar: () async {
        ref.invalidate(infraccionesProvider);
        await esperarSinError(ref.read(infraccionesProvider.future));
      },
      cabecera: CabeceraSimert(
        supertitulo: 'CONTROLADOR SIMERT',
        titulo: 'Novedades registradas',
        color: marca.cabeceraControlador,
      ),
      children: <Widget>[
        VistaAsincrona<Pagina<Infraccion>>(
          valor: infracciones,
          alReintentar: () => ref.invalidate(infraccionesProvider),
          datos: (pagina) => pagina.items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      const IconoCuadrado(
                        icono: Icons.assignment_turned_in_outlined,
                        tamano: 80,
                        circular: true,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Aún no registras novedades en este turno.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: marca.textoSuave),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final Infraccion i in pagina.items) ...<Widget>[
                      _TarjetaInfraccion(infraccion: i),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _TarjetaInfraccion extends StatelessWidget {
  const _TarjetaInfraccion({required this.infraccion});

  final Infraccion infraccion;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final String medidas = <String>[
      if (infraccion.cepo) 'cepo',
      if (infraccion.grua) 'grúa',
    ].join(' + ');
    return TarjetaSimert(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          IconoCuadrado(
            icono: infraccion.evidenciaCompleta
                ? Icons.photo_library_outlined
                : Icons.assignment_late_outlined,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${infraccion.numeroVisible} · ${infraccion.placa} · '
                  '${formatoMoneda(infraccion.montoCentavos)}'
                  '${medidas.isEmpty ? '' : ' + $medidas'}',
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${infraccion.motivo == MotivoInfraccion.sinRegistro ? 'Sin registro' : '${infraccion.minutosExcedidos} min excedidos'} · '
                  'Fotos ${infraccion.tiposConFoto.length}/${TipoEvidencia.values.length} · '
                  '${formatoFechaCorta(infraccion.creadaEn, ahora: DateTime.now())}'
                  '${infraccion.observacion == null ? '' : '\n${infraccion.observacion}'}',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: marca.textoSuave,
                  ),
                ),
              ],
            ),
          ),
          Text(
            infraccion.estado.etiqueta,
            style: tema.textTheme.labelSmall?.copyWith(
              color: marca.textoSuave,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
