import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/estado_simert.dart';
import '../../modelos/fiscalizacion.dart';
import '../../modelos/json.dart';
import '../../modelos/usuario.dart';
import '../../servicios/lector_nfc.dart';
import '../../util/formato.dart';
import '../../widgets/insignia_estado.dart';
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
    final ColorScheme esquema = tema.colorScheme;
    final Usuario? usuario = ref.watch(usuarioProvider);
    final AsyncValue<ResumenFiscalizacion> resumen = ref.watch(
      resumenFiscalizacionProvider,
    );
    final AsyncValue<Pagina<Verificacion>> verificaciones = ref.watch(
      verificacionesRecientesProvider,
    );

    return CuerpoPantalla(
      alRefrescar: () async {
        ref
          ..invalidate(resumenFiscalizacionProvider)
          ..invalidate(verificacionesRecientesProvider);
        await Future.wait(<Future<void>>[
          esperarSinError(ref.read(resumenFiscalizacionProvider.future)),
          esperarSinError(ref.read(verificacionesRecientesProvider.future)),
        ]);
      },
      children: <Widget>[
        Text(
          'CONTROLADOR SIMERT',
          style: tema.textTheme.labelLarge?.copyWith(
            color: esquema.primary,
            letterSpacing: 1.2,
          ),
        ),
        Text(
          usuario?.nombreCompleto ?? '',
          style: tema.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        VistaAsincrona<ResumenFiscalizacion>(
          valor: resumen,
          alReintentar: () => ref.invalidate(resumenFiscalizacionProvider),
          datos: (datos) => _Resumen(resumen: datos),
        ),
        const SizedBox(height: 16),
        Card(
          color: esquema.primaryContainer,
          child: InkWell(
            key: const Key('boton-verificar-nfc'),
            onTap: () => verificarPorNfc(context, ref),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: esquema.primary,
                    foregroundColor: esquema.onPrimary,
                    child: const Icon(Icons.nfc, size: 30),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Verificar vehículo',
                          style: tema.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: esquema.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          'Escanea el sticker del parabrisas',
                          style: TextStyle(color: esquema.onPrimaryContainer),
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
        const SizedBox(height: 20),
        Text(
          'Últimas verificaciones',
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        VistaAsincrona<Pagina<Verificacion>>(
          valor: verificaciones,
          alReintentar: () => ref.invalidate(verificacionesRecientesProvider),
          datos: (pagina) => pagina.items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Aún no hay verificaciones en este turno.'),
                )
              : Card(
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

class _Resumen extends StatelessWidget {
  const _Resumen({required this.resumen});

  final ResumenFiscalizacion resumen;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final TurnoControlador? turno = resumen.turno;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          turno == null
              ? 'Sin turno asignado · desde las ${formatoHora(resumen.desdeEn)}'
              : 'Turno ${formatoHora(turno.inicioEn)}–${formatoHora(turno.finEn)}'
                    ' · Sector asignado: Zona ${turno.zonaCodigo} · '
                    '${turno.zonaNombre}',
          style: tema.textTheme.bodyMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _Contador(
                etiqueta: 'Verificados',
                valor: resumen.verificados,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Contador(
                etiqueta: 'Vencidos',
                valor: resumen.porEstado[EstadoSimert.vencido] ?? 0,
                estado: EstadoSimert.vencido,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Contador(
                etiqueta: 'Sin sesión',
                valor: resumen.porEstado[EstadoSimert.sinSesion] ?? 0,
                estado: EstadoSimert.sinSesion,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.etiqueta, required this.valor, this.estado});

  final String etiqueta;
  final int valor;
  final EstadoSimert? estado;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '$valor',
              style: tema.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: estado == EstadoSimert.vencido
                    ? tema.colorScheme.error
                    : null,
              ),
            ),
            Text(etiqueta, maxLines: 2, style: tema.textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

class _FilaVerificacion extends StatelessWidget {
  const _FilaVerificacion({required this.verificacion});

  final Verificacion verificacion;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        verificacion.placa,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${verificacion.tramoNombre ?? 'Sin tramo'} · '
        '${formatoHora(verificacion.creadaEn)}',
      ),
      trailing: InsigniaEstado(estado: verificacion.estadoFiscal, densa: true),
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

  Future<void> _procesar() async {
    try {
      final LecturaSticker lectura = await ref
          .read(lectorNfcProvider)
          .leerSticker();
      if (!mounted) {
        return;
      }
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
    return AlertDialog(
      icon: const Icon(Icons.nfc, size: 40),
      title: Text(
        _error != null
            ? 'No se pudo verificar'
            : _consultando
            ? 'Consultando estado…'
            : 'Acerca el teléfono al parabrisas',
      ),
      content: _error != null
          ? Text(_error!)
          : const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(),
            ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            ref.read(lectorNfcProvider).cancelar();
            Navigator.of(context).pop();
          },
          child: Text(_error != null ? 'Cerrar' : 'Cancelar'),
        ),
      ],
    );
  }
}
