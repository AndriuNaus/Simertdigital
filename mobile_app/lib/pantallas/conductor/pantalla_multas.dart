import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../datos/api/simert_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/vehiculo.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';

/// Multas del conductor (Res. 33-A-2025).
///
/// * Art. 11: consulta de boletas por placa (`GET /infracciones?placa=`). Las
///   de sus vehículos se cargan solas; otra placa se puede consultar a mano y
///   la API la devuelve sin fotos ni observación.
/// * Art. 16 y 17: pago voluntario con el saldo dentro de los 10 días hábiles
///   (`POST /infracciones/{id}/pago`, con `Idempotency-Key`). La impugnación
///   se presenta ante la DMTT; la app solo muestra su estado.
class PantallaMultas extends ConsumerStatefulWidget {
  const PantallaMultas({super.key});

  @override
  ConsumerState<PantallaMultas> createState() => _PantallaMultasState();
}

class _PantallaMultasState extends ConsumerState<PantallaMultas> {
  final TextEditingController _placa = TextEditingController();
  final Map<String, String> _clavesPago = <String, String>{};
  String? _pagando;
  bool _consultando = false;
  String? _errorConsulta;
  ({String placa, List<Infraccion> items})? _otraPlaca;

  @override
  void dispose() {
    _placa.dispose();
    super.dispose();
  }

  Future<void> _consultarOtra() async {
    final String? placa = normalizarPlaca(_placa.text);
    if (placa == null) {
      setState(() => _errorConsulta = 'La placa tiene el formato ABC-1234.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _consultando = true;
      _errorConsulta = null;
    });
    try {
      final items = await ref.read(apiProvider).infraccionesPorPlaca(placa);
      setState(() => _otraPlaca = (placa: placa, items: items.items));
    } on ErrorApi catch (error) {
      setState(() => _errorConsulta = mensajeDeError(error));
    } finally {
      if (mounted) {
        setState(() => _consultando = false);
      }
    }
  }

  Future<void> _pagar(Infraccion infraccion) async {
    final String monto = formatoMoneda(infraccion.montoCentavos);
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pagar boleta ${infraccion.numeroVisible}'),
        content: Text(
          'Se debitarán $monto de tu saldo. Al pagar aceptas la sanción y la '
          'boleta queda cerrada.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmar-pago-multa'),
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Pagar $monto'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) {
      return;
    }
    setState(() => _pagando = infraccion.id);
    try {
      await ref
          .read(apiProvider)
          .pagarInfraccion(
            infraccion.id,
            claveIdempotencia: _clavesPago.putIfAbsent(
              infraccion.id,
              nuevaClaveIdempotencia,
            ),
          );
      ref
        ..invalidate(multasProvider)
        ..invalidate(billeteraProvider);
      if (mounted) {
        mostrarMensaje(context, 'Boleta ${infraccion.numeroVisible} pagada.');
      }
    } on ErrorApi catch (error) {
      if (mounted) {
        mostrarMensaje(context, mensajeDeError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _pagando = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AsyncValue<List<Infraccion>> multas = ref.watch(multasProvider);
    final Set<String> propias = <String>{
      for (final Vehiculo v
          in ref.watch(vehiculosProvider).value ?? const <Vehiculo>[])
        v.placa,
    };
    final ({String placa, List<Infraccion> items})? otra = _otraPlaca;

    return LienzoSimert(
      cabeceraFija: false,
      respetarInferior: false,
      alRefrescar: () async {
        ref.invalidate(multasProvider);
        await esperarSinError(ref.read(multasProvider.future));
      },
      cabecera: const CabeceraSimert(
        titulo: 'Multas',
        subtitulo: 'Boletas de citación de tus vehículos',
      ),
      children: <Widget>[
        VistaAsincrona<List<Infraccion>>(
          valor: multas,
          alReintentar: () => ref.invalidate(multasProvider),
          datos: (lista) => lista.isEmpty
              ? TarjetaSimert(
                  key: const Key('sin-multas'),
                  relleno: const EdgeInsets.all(20),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.verified_outlined, color: marca.verdeTexto),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Tus vehículos no tienen boletas.'),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final Infraccion i in lista) ...<Widget>[
                      TarjetaMulta(
                        infraccion: i,
                        pagando: _pagando == i.id,
                        alPagar:
                            i.pagable &&
                                propias.contains(i.placa) &&
                                _pagando == null
                            ? () => _pagar(i)
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 8),
        EtiquetaCampo('Consultar otra placa'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: TextField(
                key: const Key('campo-placa-multas'),
                controller: _placa,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _consultarOtra(),
                decoration: InputDecoration(
                  hintText: 'PBA-4471',
                  errorText: _errorConsulta,
                ),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              key: const Key('boton-consultar-multas'),
              style: EstilosBoton.negro(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(0, 52)),
              ),
              onPressed: _consultando ? null : _consultarOtra,
              child: _consultando
                  ? const CargandoBoton()
                  : const Text('Consultar'),
            ),
          ],
        ),
        if (otra != null) ...<Widget>[
          const SizedBox(height: 12),
          if (otra.items.isEmpty)
            Text(
              '${otra.placa} no tiene boletas.',
              key: const Key('otra-placa-sin-multas'),
              style: tema.textTheme.bodyMedium?.copyWith(
                color: marca.textoSuave,
              ),
            )
          else
            for (final Infraccion i in otra.items) ...<Widget>[
              TarjetaMulta(infraccion: i),
              const SizedBox(height: 12),
            ],
        ],
        const SizedBox(height: 12),
        const AvisoSimert(
          icono: Icons.info_outline,
          child: Text(
            'Tienes 10 días hábiles desde la boleta para pagarla o impugnarla '
            'ante la DMTT. Vencido el plazo, el expediente pasa a la Comisaría '
            'Municipal (Res. 33-A-2025, Art. 16 y 17).',
          ),
        ),
      ],
    );
  }
}

/// Tarjeta de una boleta: número, placa, motivo, monto, estado y plazo.
class TarjetaMulta extends StatelessWidget {
  const TarjetaMulta({
    super.key,
    required this.infraccion,
    this.alPagar,
    this.pagando = false,
  });

  final Infraccion infraccion;
  final VoidCallback? alPagar;
  final bool pagando;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Infraccion i = infraccion;
    final TextStyle? suave = tema.textTheme.bodySmall?.copyWith(
      color: marca.textoSuave,
    );
    final String medidas = <String>[
      if (i.cepo) 'cepo',
      if (i.grua) 'grúa',
    ].join(' + ');
    final String plazo = switch (i.estado) {
      EstadoInfraccion.pagada when i.pagadaEn != null =>
        'Pagada el ${formatoFecha(i.pagadaEn!)}',
      EstadoInfraccion.registrada when i.plazoVigente =>
        'Pagar o impugnar hasta el ${formatoFecha(i.vencePlazoEn)}',
      EstadoInfraccion.registrada =>
        'Plazo vencido el ${formatoFecha(i.vencePlazoEn)}',
      _ => i.motivoEstado ?? i.estado.etiqueta,
    };

    return TarjetaSimert(
      key: Key('multa-${i.id}'),
      colorBorde: alPagar != null ? marca.bordeAviso : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              IconoCuadrado(
                icono: i.estado == EstadoInfraccion.pagada
                    ? Icons.task_alt
                    : Icons.receipt_long_outlined,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${i.numeroVisible} · ${i.placa}',
                      style: tema.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      i.motivo == MotivoInfraccion.sinRegistro
                          ? i.motivo.etiqueta
                          : '${i.motivo.etiqueta} · ${i.minutosExcedidos} min',
                      style: suave,
                    ),
                    Text(
                      formatoFechaCorta(i.creadaEn, ahora: DateTime.now()),
                      style: suave,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    formatoMoneda(i.montoCentavos),
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (medidas.isNotEmpty) Text('+ $medidas', style: suave),
                  Text(
                    i.estado.etiqueta,
                    key: Key('estado-multa-${i.id}'),
                    style: tema.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(plazo, style: suave),
          if (i.evidencias.isNotEmpty)
            Text(
              'Fotos de evidencia: ${i.evidencias.length} de '
              '${TipoEvidencia.values.length}',
              style: suave,
            ),
          if (alPagar != null || pagando) ...<Widget>[
            const SizedBox(height: 12),
            FilledButton(
              key: Key('boton-pagar-${i.id}'),
              onPressed: alPagar,
              child: pagando
                  ? const CargandoBoton()
                  : Text(
                      'Pagar ${formatoMoneda(i.montoCentavos)} con mi saldo',
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
