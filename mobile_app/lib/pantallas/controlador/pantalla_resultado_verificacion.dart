import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../modelos/estado_simert.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/parqueo.dart';
import '../../modelos/vehiculo.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import 'formulario_boleta.dart';

/// Pantallas 11 y 12 del PDF — Resultado de la verificación (`ConsultaFiscal`)
/// y, si está VENCIDO o SIN SESIÓN, emisión de la boleta con sus 3 fotos
/// (Res. 33-A-2025, Art. 14 y 15; ver [FormularioBoleta]).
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
    final bool sinSesion = consulta.estadoFiscal == EstadoSimert.sinSesion;
    final AppLocalizations l = AppLocalizations.of(context);

    return Scaffold(
      body: LienzoSimert(
        cabecera: _Cabecera(consulta: consulta),
        pie: vencido || sinSesion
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
          if (vencido)
            FormularioBoleta(
              motivo: MotivoInfraccion.excesoTiempo,
              placa: consulta.vehiculo.placa,
              sesionId: sesion!.id,
              sugerida: consulta.infraccionSugerida,
            ),
          if (sinSesion) _SeccionSinRegistro(consulta: consulta),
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
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.marca.textoSuave),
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

/// SIN SESIÓN (Art. 15): aviso y, a pedido, boleta por no registro. Con
/// salvoconducto de discapacidad vigente no se sanciona (Art. 8): se muestra
/// el salvoconducto en su lugar. El eléctrico no paga pero sí registra la
/// ocupación, igual que en el backend.
class _SeccionSinRegistro extends StatefulWidget {
  const _SeccionSinRegistro({required this.consulta});

  final ConsultaFiscal consulta;

  @override
  State<_SeccionSinRegistro> createState() => _SeccionSinRegistroState();
}

class _SeccionSinRegistroState extends State<_SeccionSinRegistro> {
  bool _emitiendo = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AppLocalizations l = AppLocalizations.of(context);
    final ExoneracionVehiculo? exoneracion =
        widget.consulta.vehiculo.exoneracion;

    if (exoneracion != null &&
        exoneracion.vigente &&
        exoneracion.esDiscapacidad) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TarjetaSimert(
            key: const Key('vehiculo-exonerado'),
            colorBorde: marca.verde,
            child: Row(
              children: <Widget>[
                Icon(Icons.accessible_rounded, color: marca.verdeTexto),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l.boletaExonerado(exoneracion.beneficiario ?? '—'),
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l.boletaExoneradoTexto(
                          exoneracion.salvoconductoCodigo ?? '—',
                        ),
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
          const SizedBox(height: 18),
          FilledButton.icon(
            key: const Key('boton-verificar-siguiente'),
            style: EstilosBoton.negro(context),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.contactless_outlined),
            label: Text(l.verificacionSiguiente),
          ),
        ],
      );
    }

    if (_emitiendo) {
      return FormularioBoleta(
        motivo: MotivoInfraccion.sinRegistro,
        placa: widget.consulta.vehiculo.placa,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AvisoSimert(
          icono: Icons.report_gmailerrorred_outlined,
          conBorde: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l.boletaSinRegistroTitulo,
                style: tema.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(l.boletaSinRegistroTexto),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          key: const Key('boton-emitir-sin-registro'),
          onPressed: () => setState(() => _emitiendo = true),
          icon: const Icon(Icons.receipt_long_outlined),
          label: Text(l.boletaEmitirSinRegistro),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('boton-verificar-siguiente'),
          style: EstilosBoton.negro(context),
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.contactless_outlined),
          label: Text(l.verificacionSiguiente),
        ),
      ],
    );
  }
}
