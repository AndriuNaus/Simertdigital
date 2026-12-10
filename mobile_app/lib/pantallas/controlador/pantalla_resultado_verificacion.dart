import 'package:flutter/material.dart';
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
    final ThemeData tema = Theme.of(context);
    final AppLocalizations l = AppLocalizations.of(context);
    final SimertEstadoColors colores = tema.extension<SimertEstadoColors>()!;
    final ({Color fondo, Color texto}) par = colores.coloresPara(
      consulta.estadoFiscal,
    );
    final SesionParqueo? sesion = consulta.sesion;
    final bool vencido =
        consulta.estadoFiscal == EstadoSimert.vencido && sesion != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.verificacionTitulo),
        backgroundColor: par.fondo,
        foregroundColor: par.texto,
      ),
      body: SafeArea(
        top: false,
        child: CuerpoPantalla(
          anchoMaximo: 600,
          children: <Widget>[
            _Cabecera(consulta: consulta, fondo: par.fondo, texto: par.texto),
            const SizedBox(height: 16),
            _TarjetaVehiculo(consulta: consulta),
            const SizedBox(height: 16),
            if (vencido)
              _FormularioNovedad(consulta: consulta, sesion: sesion)
            else
              FilledButton.icon(
                key: const Key('boton-verificar-siguiente'),
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.nfc),
                label: Text(l.verificacionSiguiente),
              ),
          ],
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.consulta,
    required this.fondo,
    required this.texto,
  });

  final ConsultaFiscal consulta;
  final Color fondo;
  final Color texto;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final AppLocalizations l = AppLocalizations.of(context);
    final SesionParqueo? sesion = consulta.sesion;
    final String detalle = switch (consulta.estadoFiscal) {
      EstadoSimert.activo when sesion != null => l.verificacionQuedan(
        sesion.minutosRestantes,
        formatoHora(sesion.venceEn),
      ),
      EstadoSimert.enGracia when sesion != null => l.verificacionEnGracia(
        formatoHora(sesion.venceEn),
      ),
      EstadoSimert.vencido when sesion != null => l.verificacionVencido(
        formatoDuracion(consulta.consultadoEn.difference(sesion.venceEn)),
        formatoHora(sesion.venceEn),
      ),
      _ => consulta.estadoFiscal.descripcion,
    };
    return Card(
      color: fondo,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          children: <Widget>[
            Icon(
              switch (consulta.estadoFiscal) {
                EstadoSimert.activo => Icons.check_circle_outline,
                EstadoSimert.enGracia => Icons.hourglass_bottom,
                EstadoSimert.vencido => Icons.schedule,
                EstadoSimert.sinSesion => Icons.block,
              },
              size: 64,
              color: texto,
            ),
            const SizedBox(height: 8),
            Text(
              consulta.estadoFiscal.etiqueta.replaceAll('_', ' '),
              key: const Key('estado-fiscal'),
              style: tema.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: texto,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              detalle,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge?.copyWith(color: texto),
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
    final ThemeData tema = Theme.of(context);
    final AppLocalizations l = AppLocalizations.of(context);
    final SesionParqueo? sesion = consulta.sesion;
    final String metodo = switch (consulta.consultadoPor) {
      MetodoConsulta.nfc => l.verificacionMetodoNfc,
      MetodoConsulta.codigo => l.verificacionMetodoCodigo,
      MetodoConsulta.placa => l.verificacionMetodoPlaca,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: tema.colorScheme.onSurface,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  consulta.vehiculo.placa,
                  style: tema.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: DatoDetalle(
                    etiqueta: l.verificacionVehiculo,
                    valor: consulta.vehiculo.descripcion,
                  ),
                ),
                Expanded(
                  child: DatoDetalle(
                    etiqueta: l.verificacionZona,
                    valor: sesion == null ? '—' : sesion.zonaCodigo,
                  ),
                ),
              ],
            ),
            if (sesion != null) ...<Widget>[
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DatoDetalle(
                      etiqueta: l.verificacionInicio,
                      valor: formatoHora(sesion.inicioEn),
                    ),
                  ),
                  Expanded(
                    child: DatoDetalle(
                      etiqueta: l.verificacionTiempoReservado,
                      valor: formatoDuracion(
                        Duration(minutes: sesion.maximoMinutos),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(sesion.tramoNombre),
            ],
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: tema.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$metodo · ${formatoHora(consulta.consultadoEn)}',
                    style: tema.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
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
        mostrarMensaje(
          context,
          AppLocalizations.of(context).verificacionSinCamara,
        );
      }
    }
  }

  Future<void> _registrar() async {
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

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final AppLocalizations l = AppLocalizations.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final InfraccionSugerida? sugerida = widget.consulta.infraccionSugerida;
    final Infraccion? registrada = _registrada;
    final bool fotoPendiente =
        registrada != null && _foto != null && registrada.evidenciaUrl == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (sugerida != null)
          Card(
            color: esquema.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                  color: esquema.onErrorContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (registrada == null) ...<Widget>[
          TextField(
            key: const Key('campo-observacion'),
            controller: _observacion,
            maxLength: 300,
            maxLines: 3,
            decoration: InputDecoration(labelText: l.verificacionObservacion),
          ),
          const SizedBox(height: 8),
        ] else
          Card(
            child: ListTile(
              leading: Icon(Icons.check_circle, color: esquema.primary),
              title: Text(
                l.verificacionNovedadRegistrada(
                  formatoMoneda(registrada.montoCentavos),
                ),
              ),
              subtitle: Text(
                registrada.evidenciaUrl != null
                    ? l.verificacionConFoto
                    : fotoPendiente
                    ? l.verificacionFaltaFoto
                    : l.verificacionSinFoto,
              ),
            ),
          ),
        if (registrada == null || fotoPendiente)
          OutlinedButton.icon(
            onPressed: _enviando ? null : _tomarFoto,
            icon: Icon(
              _foto == null ? Icons.photo_camera_outlined : Icons.check,
            ),
            label: Text(
              _foto == null
                  ? l.verificacionAdjuntarFoto
                  : l.verificacionFotoLista(_foto!.nombreArchivo),
            ),
          ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: esquema.error)),
        ],
        const SizedBox(height: 16),
        if (registrada == null || fotoPendiente)
          FilledButton.icon(
            key: const Key('boton-registrar-novedad'),
            style: FilledButton.styleFrom(
              backgroundColor: esquema.error,
              foregroundColor: esquema.onError,
            ),
            onPressed: _enviando ? null : _registrar,
            icon: const Icon(Icons.assignment_late_outlined),
            label: Text(
              fotoPendiente
                  ? l.verificacionSubirFoto
                  : l.verificacionRegistrarNovedad,
            ),
          )
        else
          FilledButton.icon(
            key: const Key('boton-verificar-siguiente'),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.nfc),
            label: Text(l.verificacionSiguiente),
          ),
        if (registrada == null)
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.verificacionOmitir),
          ),
      ],
    );
  }
}
