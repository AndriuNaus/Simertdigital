import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../modelos/estado_simert.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/parqueo.dart';
import '../../servicios/selector_foto.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';

/// Pantallas 11 y 12 del PDF — Resultado de la verificación (`ConsultaFiscal`)
/// y, si está VENCIDO, registro de la novedad
/// (`POST /fiscalizacion/infracciones`) con foto opcional
/// (`POST /fiscalizacion/infracciones/{id}/evidencia`).
///
/// Devuelve `true` al cerrar si el controlador pidió verificar el siguiente.
class PantallaResultadoVerificacion extends StatelessWidget {
  const PantallaResultadoVerificacion({super.key, required this.consulta});

  final ConsultaFiscal consulta;

  @override
  Widget build(BuildContext context) {
    final SesionParqueo? sesion = consulta.sesion;
    final bool vencido =
        consulta.estadoFiscal == EstadoSimert.vencido && sesion != null;
    final AppLocalizations l = AppLocalizations.of(context);

    return Scaffold(
      body: LienzoSimert(
        cabecera: _Cabecera(consulta: consulta),
        pie: vencido
            ? null
            : <Widget>[
                FilledButton.icon(
                  key: const Key('boton-verificar-siguiente'),
                  style: EstilosBoton.negro(context),
                  onPressed: () => Navigator.of(context).pop(true),
                  icon: const Icon(Icons.contactless_outlined),
                  label: Text(l.verificacionSiguiente),
                ),
              ],
        children: <Widget>[
          _TarjetaVehiculo(consulta: consulta),
          const SizedBox(height: 12),
          _SelloLectura(consulta: consulta),
          const SizedBox(height: 16),
          if (vencido) _FormularioNovedad(consulta: consulta, sesion: sesion!),
        ],
      ),
    );
  }
}

/// Cabecera de color sólido según el estado (verde, naranja, rojo, negro).
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.consulta});

  final ConsultaFiscal consulta;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final SimertEstadoColors colores = tema.extension<SimertEstadoColors>()!;
    final Color fondo = colores.solidoPara(consulta.estadoFiscal);
    final SesionParqueo? sesion = consulta.sesion;
    final AppLocalizations l = AppLocalizations.of(context);
    final String detalle = switch (consulta.estadoFiscal) {
      EstadoSimert.activo when sesion != null =>
        l.verificacionQuedan(
          sesion.minutosRestantes,
          formatoHora(sesion.venceEn),
        ),
      EstadoSimert.enGracia when sesion != null =>
        l.verificacionEnGracia(formatoHora(sesion.venceEn)),
      EstadoSimert.vencido when sesion != null =>
        l.verificacionVencido(
          formatoDuracion(consulta.consultadoEn.difference(sesion.venceEn)),
          formatoHora(sesion.venceEn),
        ),
      _ => l.verificacionSinParqueo,
    };
    final IconData icono = switch (consulta.estadoFiscal) {
      EstadoSimert.activo => Icons.check_rounded,
      EstadoSimert.enGracia => Icons.hourglass_bottom_rounded,
      EstadoSimert.vencido => Icons.schedule_rounded,
      EstadoSimert.sinSesion => Icons.block_rounded,
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: BoxDecoration(
          color: fondo,
          border: Border(bottom: BorderSide(color: marca.franja, width: 5)),
        ),
        padding: EdgeInsets.fromLTRB(
          8,
          MediaQuery.paddingOf(context).top + 8,
          20,
          26,
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  color: marca.sobreCabecera,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.chevron_left, size: 28),
                ),
                Expanded(
                  child: Text(
                    l.verificacionTitulo,
                    style: tema.textTheme.titleSmall?.copyWith(
                      color: marca.sobreCabecera,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: marca.sobreCabecera,
                shape: BoxShape.circle,
              ),
              child: Icon(icono, size: 58, color: fondo),
            ),
            const SizedBox(height: 14),
            Text(
              consulta.estadoFiscal.textoVisible,
              key: const Key('estado-fiscal'),
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineLarge?.copyWith(
                color: marca.sobreCabecera,
                fontSize: 40,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              detalle,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge?.copyWith(
                color: marca.sobreCabecera,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaVehiculo extends StatelessWidget {
  const _TarjetaVehiculo({required this.consulta});

  final ConsultaFiscal consulta;

  @override
  Widget build(BuildContext context) {
    final SesionParqueo? sesion = consulta.sesion;
    final AppLocalizations l = AppLocalizations.of(context);
    final String vehiculo = <String>[
      '${consulta.vehiculo.marca} ${consulta.vehiculo.modelo}',
      if (consulta.vehiculo.color != null &&
          consulta.vehiculo.color!.isNotEmpty)
        consulta.vehiculo.color!,
    ].join(' · ');
    return TarjetaSimert(
      relleno: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: FittedBox(
              child: PlacaVehiculo(placa: consulta.vehiculo.placa),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: DatoCaja(
                  etiqueta: l.verificacionVehiculo,
                  valor: vehiculo,
                  sinFondo: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DatoCaja(
                  etiqueta: l.verificacionZona,
                  valor: sesion == null ? '—' : sesion.zonaCodigo,
                  sinFondo: true,
                ),
              ),
            ],
          ),
          if (sesion != null) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: DatoCaja(
                    etiqueta: l.verificacionInicio,
                    valor: formatoHora(sesion.inicioEn),
                    sinFondo: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DatoCaja(
                    etiqueta: l.verificacionTiempoReservado,
                    valor: formatoDuracionCorta(
                      Duration(minutes: sesion.maximoMinutos),
                    ),
                    sinFondo: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              sesion.tramoNombre,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.marca.textoSuave,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Sticker auténtico · lectura en 0,9 s" → cómo se encontró el vehículo.
class _SelloLectura extends StatelessWidget {
  const _SelloLectura({required this.consulta});

  final ConsultaFiscal consulta;

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    final AppLocalizations l = AppLocalizations.of(context);
    final String metodo = switch (consulta.consultadoPor) {
      MetodoConsulta.nfc => l.verificacionMetodoNfc,
      MetodoConsulta.codigo => l.verificacionMetodoCodigo,
      MetodoConsulta.placa => l.verificacionMetodoPlaca,
    };
    return TarjetaSimert(
      relleno: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          Icon(
            consulta.consultadoPor == MetodoConsulta.nfc
                ? Icons.verified_user_outlined
                : Icons.keyboard_outlined,
            size: 20,
            color: marca.verdeTexto,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$metodo · ${formatoHora(consulta.consultadoEn)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Registro de la novedad para un vehículo VENCIDO. El monto lo calcula el
/// servidor; aquí solo se muestra la sanción sugerida.
class _FormularioNovedad extends ConsumerStatefulWidget {
  const _FormularioNovedad({required this.consulta, required this.sesion});

  final ConsultaFiscal consulta;
  final SesionParqueo sesion;

  @override
  ConsumerState<_FormularioNovedad> createState() => _FormularioNovedadState();
}

class _FormularioNovedadState extends ConsumerState<_FormularioNovedad> {
  final TextEditingController _observacion = TextEditingController();
  FotoEvidencia? _foto;
  Infraccion? _registrada;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _observacion.dispose();
    super.dispose();
  }

  Future<void> _tomarFoto() async {
    try {
      final FotoEvidencia? foto = await ref
          .read(selectorFotoProvider)
          .tomarFoto();
      if (foto != null && mounted) {
        setState(() => _foto = foto);
      }
    } on Object {
      if (mounted) {
        mostrarMensaje(context, AppLocalizations.of(context).verificacionSinCamara);
      }
    }
  }

  Future<void> _registrar() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      Infraccion infraccion =
          _registrada ??
          await ref
              .read(apiProvider)
              .registrarInfraccion(
                sesionId: widget.sesion.id,
                observacion: _observacion.text.trim(),
              );
      setState(() => _registrada = infraccion);
      final FotoEvidencia? foto = _foto;
      if (foto != null && infraccion.evidenciaUrl == null) {
        infraccion = await ref
            .read(apiProvider)
            .adjuntarEvidencia(
              infraccionId: infraccion.id,
              bytes: foto.bytes,
              nombreArchivo: foto.nombreArchivo,
            );
        setState(() => _registrada = infraccion);
      }
      ref.invalidate(infraccionesProvider);
      if (mounted) {
        mostrarMensaje(
          context,
          AppLocalizations.of(
            context,
          ).verificacionNovedadRegistradaMensaje(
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

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final InfraccionSugerida? sugerida = widget.consulta.infraccionSugerida;
    final AppLocalizations l = AppLocalizations.of(context);
    final Infraccion? registrada = _registrada;
    final bool fotoPendiente =
        registrada != null && _foto != null && registrada.evidenciaUrl == null;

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
            colorBorde: marca.verde,
            child: Row(
              children: <Widget>[
                Icon(Icons.check_circle, color: marca.verdeTexto),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l.verificacionNovedadRegistrada(
                          formatoMoneda(registrada.montoCentavos),
                        ),
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        registrada.evidenciaUrl != null
                            ? l.verificacionConFoto
                            : fotoPendiente
                            ? l.verificacionFaltaFoto
                            : l.verificacionSinFoto,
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
        if (registrada == null || fotoPendiente) ...<Widget>[
          const SizedBox(height: 10),
          _BotonFoto(
            foto: _foto,
            alTocar: _enviando ? null : _tomarFoto,
          ),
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
        if (registrada == null || fotoPendiente)
          FilledButton(
            key: const Key('boton-registrar-novedad'),
            onPressed: _enviando ? null : _registrar,
            child: _enviando
                ? const CargandoBoton()
                : Text(
                    fotoPendiente
                        ? l.verificacionSubirFoto
                        : l.verificacionRegistrarNovedad,
                  ),
          )
        else
          FilledButton.icon(
            key: const Key('boton-verificar-siguiente'),
            style: EstilosBoton.negro(context),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.contactless_outlined),
            label: Text(l.verificacionSiguiente),
          ),
        if (registrada == null)
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l.verificacionOmitir),
            ),
          ),
      ],
    );
  }
}

/// Botón con borde punteado "Adjuntar foto de evidencia".
class _BotonFoto extends StatelessWidget {
  const _BotonFoto({required this.foto, required this.alTocar});

  final FotoEvidencia? foto;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final bool lista = foto != null;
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                lista ? Icons.check_circle_outline : Icons.photo_camera_outlined,
                color: lista ? marca.verdeTexto : tema.colorScheme.onSurface,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  lista
                      ? l.verificacionFotoLista(foto!.nombreArchivo)
                      : l.verificacionAdjuntarFoto,
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
