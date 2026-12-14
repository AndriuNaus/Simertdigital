import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/estado_simert.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/json.dart';
import '../../modelos/usuario.dart';
import '../../servicios/lector_nfc.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/insignia_estado.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_busqueda_manual.dart';
import 'pantalla_resultado_verificacion.dart';

/// Lee el sticker con NFC, consulta `GET /fiscalizacion/consulta?nfc_uid=` y
/// abre el resultado. Si el controlador pide "verificar siguiente", repite.
Future<void> verificarPorNfc(BuildContext context, WidgetRef ref) async {
  bool repetir = true;
  while (repetir) {
    repetir = false;
    if (!context.mounted) {
      return;
    }
    final ConsultaFiscal? consulta = await showDialog<ConsultaFiscal>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DialogoLectura(),
    );
    if (consulta == null || !context.mounted) {
      return;
    }
    final bool? siguiente = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PantallaResultadoVerificacion(consulta: consulta),
      ),
    );
    ref
      ..invalidate(resumenFiscalizacionProvider)
      ..invalidate(verificacionesRecientesProvider);
    repetir = siguiente ?? false;
  }
}

/// Pantalla 10 del PDF — Inicio del controlador (`GET /fiscalizacion/resumen`
/// y `GET /fiscalizacion/verificaciones`).
class PantallaInicioControlador extends ConsumerWidget {
  const PantallaInicioControlador({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AsyncValue<Pagina<Verificacion>> verificaciones = ref.watch(
      verificacionesRecientesProvider,
    );

    return LienzoSimert(
      cabeceraFija: false,
      respetarInferior: false,
      alRefrescar: () async {
        ref
          ..invalidate(resumenFiscalizacionProvider)
          ..invalidate(verificacionesRecientesProvider);
        await Future.wait(<Future<void>>[
          esperarSinError(ref.read(resumenFiscalizacionProvider.future)),
          esperarSinError(ref.read(verificacionesRecientesProvider.future)),
        ]);
      },
      cabecera: const _CabeceraControlador(),
      children: <Widget>[
        Material(
          color: marca.amarillo,
          borderRadius: BorderRadius.circular(22),
          elevation: 3,
          shadowColor: marca.amarillo.withValues(alpha: 0.5),
          child: InkWell(
            key: const Key('boton-verificar-nfc'),
            borderRadius: BorderRadius.circular(22),
            onTap: () => verificarPorNfc(context, ref),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
              child: Row(
                children: <Widget>[
                  IconoCuadrado(
                    icono: Icons.contactless_outlined,
                    tamano: 60,
                    circular: true,
                    fondo: marca.negro,
                    color: marca.amarillo,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Verificar vehículo',
                          style: tema.textTheme.titleLarge?.copyWith(
                            color: marca.sobreAmarillo,
                          ),
                        ),
                        Text(
                          'Escanea el sticker del parabrisas',
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: marca.sobreAmarillo,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('boton-busqueda-manual'),
          style: EstilosBoton.blanco(context),
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PantallaBusquedaManual(),
              ),
            );
            ref
              ..invalidate(resumenFiscalizacionProvider)
              ..invalidate(verificacionesRecientesProvider);
          },
          icon: const Icon(Icons.keyboard_outlined),
          label: const Text('Buscar por placa o código'),
        ),
        const SizedBox(height: 22),
        const TituloSeccion(titulo: 'Últimas verificaciones'),
        VistaAsincrona<Pagina<Verificacion>>(
          valor: verificaciones,
          alReintentar: () => ref.invalidate(verificacionesRecientesProvider),
          datos: (pagina) => pagina.items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Aún no hay verificaciones en este turno.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: marca.textoSuave),
                  ),
                )
              : TarjetaSimert(
                  relleno: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: <Widget>[
                      for (int i = 0; i < pagina.items.length; i++) ...<Widget>[
                        if (i > 0) const Divider(),
                        _FilaVerificacion(verificacion: pagina.items[i]),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// Cabecera negra con nombre, turno y contadores.
class _CabeceraControlador extends ConsumerWidget {
  const _CabeceraControlador();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Usuario? usuario = ref.watch(usuarioProvider);
    final AsyncValue<ResumenFiscalizacion> resumen = ref.watch(
      resumenFiscalizacionProvider,
    );
    final ResumenFiscalizacion? datos = resumen.value;
    final TurnoControlador? turno = datos?.turno;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: BoxDecoration(
          color: marca.cabeceraControlador,
          border: Border(bottom: BorderSide(color: marca.franja, width: 5)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 16,
          20,
          20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                Text(
                  'CONTROLADOR SIMERT',
                  style: tema.textTheme.labelMedium?.copyWith(
                    color: marca.amarillo,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                if (turno != null)
                  Text(
                    'Turno ${formatoHora(turno.inicioEn)}–'
                    '${formatoHora(turno.finEn)}',
                    style: tema.textTheme.labelMedium?.copyWith(
                      color: marca.sobreCabecera,
                    ),
                  )
                else if (datos != null)
                  Text(
                    'Sin turno · desde ${formatoHora(datos.desdeEn)}',
                    style: tema.textTheme.labelMedium?.copyWith(
                      color: marca.sobreCabecera,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              usuario?.nombreCompleto ?? '',
              style: tema.textTheme.headlineSmall?.copyWith(
                color: marca.sobreCabecera,
              ),
            ),
            if (turno != null)
              Text(
                'Sector asignado: Zona ${turno.zonaCodigo} · ${turno.zonaNombre}',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: marca.sobreCabecera.withValues(alpha: 0.75),
                ),
              ),
            const SizedBox(height: 16),
            switch (resumen) {
              AsyncError(:final Object error) => Text(
                mensajeDeError(error),
                style: TextStyle(color: marca.sobreCabecera),
              ),
              _ when datos == null => const Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: CircularProgressIndicator()),
              ),
              _ => Row(
                children: <Widget>[
                  Expanded(
                    child: _Contador(
                      etiqueta: 'Verificados',
                      valor: datos!.verificados,
                      color: marca.sobreCabecera,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Contador(
                      etiqueta: 'Vencidos',
                      valor: datos.porEstado[EstadoSimert.vencido] ?? 0,
                      color: marca.sobreCabeceraSuave,
                      enfasis: marca.mapaZona,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Contador(
                      etiqueta: 'Sin sesión',
                      valor: datos.porEstado[EstadoSimert.sinSesion] ?? 0,
                      color: marca.sobreCabecera,
                      enfasis: marca.amarillo,
                    ),
                  ),
                ],
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({
    required this.etiqueta,
    required this.valor,
    required this.color,
    this.enfasis,
  });

  final String etiqueta;
  final int valor;
  final Color color;
  final Color? enfasis;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$valor',
            style: tema.textTheme.headlineSmall?.copyWith(
              color: enfasis ?? color,
            ),
          ),
          Text(
            etiqueta,
            maxLines: 2,
            style: tema.textTheme.labelMedium?.copyWith(
              color: color.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaVerificacion extends StatelessWidget {
  const _FilaVerificacion({required this.verificacion});

  final Verificacion verificacion;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: <Widget>[
          Text(
            verificacion.placa,
            style: tema.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${verificacion.tramoNombre ?? 'Sin tramo'} · '
              '${formatoHora(verificacion.creadaEn)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tema.textTheme.bodySmall?.copyWith(
                color: context.marca.textoSuave,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InsigniaEstado(estado: verificacion.estadoFiscal, densa: true),
        ],
      ),
    );
  }
}

/// Diálogo mientras se lee el sticker y se consulta al servidor.
class _DialogoLectura extends ConsumerStatefulWidget {
  const _DialogoLectura();

  @override
  ConsumerState<_DialogoLectura> createState() => _DialogoLecturaState();
}

class _DialogoLecturaState extends ConsumerState<_DialogoLectura> {
  String? _error;
  bool _consultando = false;

  @override
  void initState() {
    super.initState();
    _procesar();
  }

  void _reintentar() {
    setState(() {
      _error = null;
      _consultando = false;
    });
    _procesar();
  }

  Future<void> _procesar() async {
    try {
      final LecturaSticker lectura = await ref
          .read(lectorNfcProvider)
          .leerSticker();
      if (!mounted) {
        return;
      }
      await vibrar();
      setState(() => _consultando = true);
      final ConsultaFiscal consulta = await ref
          .read(apiProvider)
          .consultarVehiculo(nfcUid: lectura.uid);
      if (mounted) {
        Navigator.of(context).pop(consulta);
      }
    } on ErrorNfc catch (error) {
      if (mounted) {
        setState(() => _error = error.mensaje);
      }
    } on ErrorApi catch (error) {
      if (mounted) {
        setState(() => _error = mensajeDeError(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final bool conError = _error != null;
    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          PulsoSimert(
            icono: conError
                ? Icons.error_outline
                : Icons.contactless_outlined,
            tamano: 150,
            animar: !conError,
            colorCentro: conError ? marca.rosa : marca.amarillo,
            colorIcono: conError ? marca.sobreRosa : marca.negro,
          ),
          const SizedBox(height: 16),
          Text(
            conError
                ? 'No se pudo verificar'
                : _consultando
                ? 'Consultando estado…'
                : 'Acerca el teléfono al parabrisas',
            textAlign: TextAlign.center,
            style: tema.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _error ??
                'Mantén la parte trasera del celular sobre el sticker NFC '
                    'hasta sentir la vibración.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(color: marca.textoSuave),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            ref.read(lectorNfcProvider).cancelar();
            Navigator.of(context).pop();
          },
          child: Text(conError ? 'Cerrar' : 'Cancelar'),
        ),
        if (conError)
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: _reintentar,
            child: const Text('Reintentar'),
          ),
      ],
    );
  }
}
