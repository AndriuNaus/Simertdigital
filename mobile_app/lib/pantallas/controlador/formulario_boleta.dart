import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../modelos/fiscalizacion.dart';
import '../../servicios/selector_foto.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';

/// Emisión de la boleta de citación (Res. 33-A-2025, Art. 14 y 15).
///
/// * `EXCESO_TIEMPO`: pasa [sesionId] de la sesión VENCIDA.
/// * `SIN_REGISTRO`: pasa solo la [placa]; el vehículo no registró ocupación.
///
/// La boleta lleva tres fotos (incumplimiento, vehículo con placa y boleta
/// colocada). Se puede registrar con menos y completar después: la API marca
/// `evidencia_completa` cuando tiene las tres. Cada foto viaja por separado a
/// `POST /fiscalizacion/infracciones/{id}/evidencia` con su `tipo`, así un
/// fallo de red no obliga a repetir las demás.
class FormularioBoleta extends ConsumerStatefulWidget {
  const FormularioBoleta({
    super.key,
    required this.motivo,
    required this.placa,
    this.sesionId,
    this.sugerida,
    this.alTerminar,
  }) : assert(
         motivo != MotivoInfraccion.excesoTiempo || sesionId != null,
         'EXCESO_TIEMPO necesita la sesión vencida',
       );

  final MotivoInfraccion motivo;
  final String placa;
  final String? sesionId;
  final InfraccionSugerida? sugerida;

  /// "Verificar siguiente". Por defecto cierra la pantalla con `true`.
  final VoidCallback? alTerminar;

  @override
  ConsumerState<FormularioBoleta> createState() => _FormularioBoletaState();
}

class _FormularioBoletaState extends ConsumerState<FormularioBoleta> {
  final TextEditingController _observacion = TextEditingController();
  final Map<TipoEvidencia, FotoEvidencia> _fotos =
      <TipoEvidencia, FotoEvidencia>{};
  Infraccion? _registrada;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _observacion.dispose();
    super.dispose();
  }

  Set<TipoEvidencia> get _subidas =>
      _registrada?.tiposConFoto ?? const <TipoEvidencia>{};

  /// Fotos tomadas que aún no están en el servidor.
  List<TipoEvidencia> get _pendientes => <TipoEvidencia>[
    for (final TipoEvidencia tipo in TipoEvidencia.values)
      if (_fotos.containsKey(tipo) && !_subidas.contains(tipo)) tipo,
  ];

  Future<void> _tomarFoto(TipoEvidencia tipo) async {
    try {
      final FotoEvidencia? foto = await ref
          .read(selectorFotoProvider)
          .tomarFoto();
      if (foto != null && mounted) {
        setState(() => _fotos[tipo] = foto);
      }
    } on Object {
      if (mounted) {
        mostrarMensaje(
          context,
          AppLocalizations.of(context).verificacionSinCamara,
        );
      }
    }
  }

  Future<void> _registrar() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _enviando = true;
      _error = null;
    });
    final bool eraNueva = _registrada == null;
    try {
      final String observacion = _observacion.text.trim();
      Infraccion infraccion =
          _registrada ??
          await ref
              .read(apiProvider)
              .registrarInfraccion(
                motivo: widget.motivo,
                sesionId: widget.sesionId,
                placa: widget.motivo == MotivoInfraccion.sinRegistro
                    ? widget.placa
                    : null,
                observacion: observacion.isEmpty ? null : observacion,
              );
      setState(() => _registrada = infraccion);
      for (final TipoEvidencia tipo in _pendientes) {
        final FotoEvidencia foto = _fotos[tipo]!;
        infraccion = await ref
            .read(apiProvider)
            .adjuntarEvidencia(
              infraccionId: infraccion.id,
              bytes: foto.bytes,
              nombreArchivo: foto.nombreArchivo,
              tipo: tipo,
            );
        setState(() => _registrada = infraccion);
      }
      ref.invalidate(infraccionesProvider);
      if (mounted && eraNueva) {
        mostrarMensaje(
          context,
          AppLocalizations.of(context).verificacionNovedadRegistradaMensaje(
            formatoMoneda(infraccion.montoCentavos),
          ),
        );
      }
    } on ErrorApi catch (error) {
      setState(() => _error = mensajeDeError(error));
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  void _terminar() {
    final VoidCallback? alTerminar = widget.alTerminar;
    if (alTerminar != null) {
      alTerminar();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  static String etiquetaFoto(AppLocalizations l, TipoEvidencia tipo) =>
      switch (tipo) {
        TipoEvidencia.incumplimiento => l.boletaFotoIncumplimiento,
        TipoEvidencia.vehiculo => l.boletaFotoVehiculo,
        TipoEvidencia.boletaFijada => l.boletaFotoFijada,
      };

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final InfraccionSugerida? sugerida = widget.sugerida;
    final AppLocalizations l = AppLocalizations.of(context);
    final Infraccion? registrada = _registrada;
    final int total = TipoEvidencia.values.length;
    final int conFoto = registrada == null
        ? _fotos.length
        : registrada.tiposConFoto.length;
    final bool hayPendientes = registrada != null && _pendientes.isNotEmpty;
    final bool completa = registrada?.evidenciaCompleta ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (sugerida != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: marca.rosa,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.gavel_rounded, color: marca.sobreRosa),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.verificacionSancionSugerida(
                      formatoMoneda(sugerida.montoCentavos),
                      <String>[
                        if (sugerida.cepo) l.verificacionCepo,
                        if (sugerida.grua) l.verificacionGrua,
                      ].map((medida) => ' + $medida').join(),
                      sugerida.minutosExcedidos,
                    ),
                    key: const Key('sancion-sugerida'),
                    style: tema.textTheme.titleSmall?.copyWith(
                      color: marca.sobreRosa,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (registrada == null) ...<Widget>[
          EtiquetaCampo(l.verificacionObservacion),
          TextField(
            key: const Key('campo-observacion'),
            controller: _observacion,
            maxLength: 300,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: l.verificacionObservacionEjemplo,
            ),
          ),
          const SizedBox(height: 4),
        ] else
          TarjetaSimert(
            key: const Key('boleta-registrada'),
            colorBorde: completa ? marca.verde : marca.bordeAviso,
            child: Row(
              children: <Widget>[
                Icon(
                  completa ? Icons.check_circle : Icons.pending_outlined,
                  color: completa ? marca.verdeTexto : marca.sobreAviso,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${l.boletaNumero(registrada.numeroVisible)} · '
                        '${l.verificacionNovedadRegistrada(formatoMoneda(registrada.montoCentavos))}',
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        completa
                            ? l.boletaCompleta
                            : l.boletaFaltanFotos(total - conFoto),
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: marca.textoSuave,
                        ),
                      ),
                      Text(
                        l.boletaPlazo(formatoFecha(registrada.vencePlazoEn)),
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: marca.textoSuave,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (!completa) ...<Widget>[
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(child: EtiquetaCampo(l.boletaFotosTitulo)),
              Text(
                l.boletaFotosConteo(
                  registrada == null
                      ? _fotos.length
                      : {..._subidas, ..._fotos.keys}.length,
                  total,
                ),
                style: tema.textTheme.labelSmall?.copyWith(
                  color: marca.textoSuave,
                ),
              ),
            ],
          ),
          for (final TipoEvidencia tipo in TipoEvidencia.values) ...<Widget>[
            const SizedBox(height: 8),
            _BotonFoto(
              key: Key('boton-foto-${tipo.codigo}'),
              etiqueta: etiquetaFoto(l, tipo),
              foto: _fotos[tipo],
              subida: _subidas.contains(tipo),
              alTocar: _enviando || _subidas.contains(tipo)
                  ? null
                  : () => _tomarFoto(tipo),
            ),
          ],
        ],
        if (_error != null) ...<Widget>[
          const SizedBox(height: 12),
          AvisoSimert(
            icono: Icons.error_outline,
            conBorde: true,
            child: Text(_error!),
          ),
        ],
        const SizedBox(height: 18),
        if (registrada == null || hayPendientes)
          FilledButton(
            key: const Key('boton-registrar-novedad'),
            onPressed: _enviando ? null : _registrar,
            child: _enviando
                ? const CargandoBoton()
                : Text(
                    hayPendientes
                        ? l.verificacionSubirFoto
                        : widget.motivo == MotivoInfraccion.sinRegistro
                        ? l.boletaEmitirSinRegistro
                        : l.verificacionRegistrarNovedad,
                  ),
          )
        else
          FilledButton.icon(
            key: const Key('boton-verificar-siguiente'),
            style: EstilosBoton.negro(context),
            onPressed: _terminar,
            icon: const Icon(Icons.contactless_outlined),
            label: Text(l.verificacionSiguiente),
          ),
        if (registrada == null)
          Center(
            child: TextButton(
              onPressed: _terminar,
              child: Text(l.verificacionOmitir),
            ),
          ),
      ],
    );
  }
}

/// Botón de una de las tres fotos de la boleta.
class _BotonFoto extends StatelessWidget {
  const _BotonFoto({
    super.key,
    required this.etiqueta,
    required this.foto,
    required this.subida,
    required this.alTocar,
  });

  final String etiqueta;
  final FotoEvidencia? foto;
  final bool subida;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final bool lista = foto != null || subida;
    final AppLocalizations l = AppLocalizations.of(context);
    return Material(
      color: lista ? marca.tarjeta : marca.tarjetaSuave,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: lista ? marca.verde : marca.textoSuave.withValues(alpha: 0.5),
          width: 1.2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              Icon(
                subida
                    ? Icons.cloud_done_outlined
                    : lista
                    ? Icons.check_circle_outline
                    : Icons.photo_camera_outlined,
                color: lista ? marca.verdeTexto : tema.colorScheme.onSurface,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      etiqueta,
                      style: tema.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (foto != null)
                      Text(
                        l.verificacionFotoLista(foto!.nombreArchivo),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: marca.textoSuave,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
