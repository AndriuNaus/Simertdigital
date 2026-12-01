import 'package:flutter/material.dart';

import '../datos/datos_demo.dart';
import '../modelos/estado_simert.dart';
import '../modelos/vehiculo.dart';
import '../util/formato.dart';
import '../widgets/encabezado_seccion.dart';
import '../widgets/etiqueta_suave.dart';
import '../widgets/insignia_estado.dart';

/// Pantalla 2 — Conductor / Parqueo (Hector Campoverde).
///
/// Flujo RF-02/RF-03: vehículo con NFC ya vinculado, saldo virtual, orden de
/// recarga y sesión activa. La tarjeta de sesión pasa de `Column` a `Row`
/// con `LayoutBuilder` en 480 dp.
class PantallaConductor extends StatefulWidget {
  const PantallaConductor({super.key});

  @override
  State<PantallaConductor> createState() => _PantallaConductorState();
}

class _PantallaConductorState extends State<PantallaConductor> {
  static const double _tarifaHoraZonaA = 0.50;
  static const int _maximoMinutosZonaA = 120;

  double _saldo = 12.50;
  SesionParqueo? _sesion;

  @override
  void initState() {
    super.initState();
    final DateTime ahora = DateTime.now();
    // Sesión de ejemplo ya en curso (18 min transcurridos de 120).
    _sesion = SesionParqueo(
      inicio: ahora.subtract(const Duration(minutes: 18)),
      vence: ahora.add(const Duration(hours: 1, minutes: 42)),
      zona: 'Zona A',
      tarifaHora: _tarifaHoraZonaA,
      maximoMinutos: _maximoMinutosZonaA,
    );
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  void _iniciarParqueo() {
    if (_saldo < _tarifaHoraZonaA) {
      _mostrarMensaje('Saldo insuficiente. Genera una orden de recarga.');
      return;
    }
    final DateTime ahora = DateTime.now();
    setState(() {
      _sesion = SesionParqueo(
        inicio: ahora,
        vence: ahora.add(const Duration(minutes: _maximoMinutosZonaA)),
        zona: 'Zona A',
        tarifaHora: _tarifaHoraZonaA,
        maximoMinutos: _maximoMinutosZonaA,
      );
    });
    _mostrarMensaje('Geocerca validada (15 m). Sesión iniciada en Zona A.');
  }

  void _finalizarParqueo() {
    final SesionParqueo? sesion = _sesion;
    if (sesion == null) {
      return;
    }
    final int minutos = DateTime.now()
        .difference(sesion.inicio)
        .inMinutes
        .clamp(0, sesion.maximoMinutos);
    final double costo = double.parse(
      (minutos / 60 * sesion.tarifaHora).toStringAsFixed(2),
    );
    setState(() {
      _saldo = (_saldo - costo).clamp(0, double.infinity).toDouble();
      _sesion = null;
    });
    _mostrarMensaje('Sesión finalizada. Se debitó ${formatoMoneda(costo)}.');
  }

  Future<void> _recargar() async {
    final ({double monto, String codigo})? orden =
        await showDialog<({double monto, String codigo})>(
          context: context,
          builder: (context) => const DialogoRecarga(),
        );
    if (!mounted || orden == null) {
      return;
    }
    setState(() => _saldo += orden.monto);
    _mostrarMensaje(
      'Orden ${orden.codigo} por ${formatoMoneda(orden.monto)} generada. '
      'Se acreditará al conciliar el correo bancario.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;
    final DateTime ahora = DateTime.now();
    final SesionParqueo? sesion = _sesion;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const EncabezadoSeccion(
                  titulo: 'Mi vehículo',
                  subtitulo:
                      'Conductor · RF-02 (geocerca GPS) y RF-03 (recarga)',
                  icono: Icons.directions_car_filled_outlined,
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: esquema.primaryContainer,
                              foregroundColor: esquema.onPrimaryContainer,
                              child: const Icon(
                                Icons.directions_car_filled_outlined,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    vehiculoConductorDemo.placa,
                                    softWrap: true,
                                    style: textos.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  Text(
                                    '${vehiculoConductorDemo.marcaModelo} · '
                                    '${vehiculoConductorDemo.color}',
                                    softWrap: true,
                                    style: textos.bodyMedium?.copyWith(
                                      color: esquema.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            EtiquetaSuave(
                              icono: Icons.nfc,
                              texto: 'NFC ${vehiculoConductorDemo.nfcUid}',
                            ),
                            EtiquetaSuave(
                              icono: Icons.location_on_outlined,
                              texto: vehiculoConductorDemo.tramo,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.account_balance_wallet_outlined,
                                  color: esquema.primary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Saldo virtual',
                                    softWrap: true,
                                    style: textos.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const EtiquetaSuave(
                              icono: Icons.mark_email_read_outlined,
                              texto: 'Por correo',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          formatoMoneda(_saldo),
                          softWrap: true,
                          style: textos.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: esquema.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Recargas conciliadas desde el correo bancario, '
                          'sin convenio bancario directo.',
                          softWrap: true,
                          style: textos.bodySmall?.copyWith(
                            color: esquema.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _recargar,
                          icon: const Icon(Icons.add_card),
                          label: const Text('Generar orden de recarga'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _TarjetaSesion(
                  sesion: sesion,
                  ahora: ahora,
                  onIniciar: _iniciarParqueo,
                  onFinalizar: _finalizarParqueo,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(Icons.my_location, color: esquema.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Validación espacial GPS',
                                softWrap: true,
                                style: textos.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'PostGIS ST_Contains / ST_DWithin con margen '
                                'urbano de 15 m. El inicio se bloquea fuera de '
                                'los tramos autorizados de la Zona A.',
                                softWrap: true,
                                style: textos.bodySmall?.copyWith(
                                  color: esquema.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Últimos movimientos',
                  style: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: <Widget>[
                      for (
                        int i = 0;
                        i < movimientosDemo.length;
                        i++
                      ) ...<Widget>[
                        if (i > 0) const Divider(),
                        _FilaMovimiento(movimiento: movimientosDemo[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de sesión adaptable: `Column` < 480 dp, `Row` >= 480 dp.
class _TarjetaSesion extends StatelessWidget {
  const _TarjetaSesion({
    required this.sesion,
    required this.ahora,
    required this.onIniciar,
    required this.onFinalizar,
  });

  final SesionParqueo? sesion;
  final DateTime ahora;
  final VoidCallback onIniciar;
  final VoidCallback onFinalizar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;
    final SesionParqueo? sesionActual = sesion;
    final bool activa = sesionActual != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Sesión de parqueo',
                        softWrap: true,
                        style: textos.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activa
                            ? 'Cobro por minuto · reloj del servidor'
                            : 'Sin sesión activa',
                        softWrap: true,
                        style: textos.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InsigniaEstado(
                  estado: activa ? EstadoSimert.activo : EstadoSimert.sinSesion,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (sesionActual != null) ...<Widget>[
              LayoutBuilder(
                builder: (context, restricciones) {
                  // 480 dp: con tres bloques en fila por debajo de ese ancho
                  // cada uno quedaría con ~100 dp y, con textScaler 2.0, los
                  // títulos y valores se recortarían. En columna cada bloque
                  // conserva el ancho completo; desde 480 dp sí hay espacio
                  // para leer los tres en una sola fila.
                  final bool enFila = restricciones.maxWidth >= 480;
                  final List<Widget> bloques = <Widget>[
                    _BloqueSesion(
                      icono: Icons.check_circle_outline,
                      etiqueta: 'Estado',
                      child: const InsigniaEstado(
                        estado: EstadoSimert.activo,
                        densa: true,
                      ),
                    ),
                    _BloqueSesion(
                      icono: Icons.timer_outlined,
                      etiqueta: 'Tiempo restante',
                      valor: formatoDuracion(
                        Duration(minutes: sesionActual.minutosRestantes(ahora)),
                      ),
                    ),
                    _BloqueSesion(
                      icono: Icons.local_parking_outlined,
                      etiqueta: 'Zona y tarifa',
                      valor:
                          '${sesionActual.zona} · '
                          '${formatoMoneda(sesionActual.tarifaHora)}/h',
                    ),
                  ];

                  if (enFila) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (int i = 0; i < bloques.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(child: bloques[i]),
                        ],
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < bloques.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 12),
                        bloques[i],
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: <Widget>[
                  _DatoSesion(
                    icono: Icons.play_circle_outline,
                    texto: 'Inicio ${formatoHora(sesionActual.inicio)}',
                  ),
                  _DatoSesion(
                    icono: Icons.flag_outlined,
                    texto: 'Vence ${formatoHora(sesionActual.vence)}',
                  ),
                  _DatoSesion(
                    icono: Icons.timelapse,
                    texto: 'Máx. ${sesionActual.maximoMinutos ~/ 60} h',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: onFinalizar,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Finalizar parqueo'),
              ),
            ] else ...<Widget>[
              Text(
                'Acércate a un tramo autorizado: la app validará la geocerca '
                'GPS (margen 15 m) antes de iniciar la sesión.',
                softWrap: true,
                style: textos.bodyMedium?.copyWith(
                  color: esquema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onIniciar,
                icon: const Icon(Icons.play_circle_outline),
                label: const Text('Iniciar parqueo'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BloqueSesion extends StatelessWidget {
  const _BloqueSesion({
    required this.icono,
    required this.etiqueta,
    this.valor,
    this.child,
  });

  final IconData icono;
  final String etiqueta;
  final String? valor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(icono, size: 18, color: esquema.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                etiqueta,
                softWrap: true,
                style: tema.textTheme.labelMedium?.copyWith(
                  color: esquema.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (child != null)
          child!
        else
          Text(
            valor ?? '',
            softWrap: true,
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}

class _DatoSesion extends StatelessWidget {
  const _DatoSesion({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icono, size: 16, color: esquema.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            texto,
            softWrap: true,
            style: tema.textTheme.bodySmall?.copyWith(
              color: esquema.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _FilaMovimiento extends StatelessWidget {
  const _FilaMovimiento({required this.movimiento});

  final MovimientoDemo movimiento;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;
    final bool esCredito = movimiento.esCredito;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            esCredito ? Icons.south_west : Icons.north_east,
            color: esquema.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  movimiento.titulo,
                  softWrap: true,
                  style: textos.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  movimiento.detalle,
                  softWrap: true,
                  style: textos.bodySmall?.copyWith(
                    color: esquema.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${esCredito ? '+' : '-'}'
            '${formatoMoneda(movimiento.monto.abs())}',
            softWrap: true,
            style: textos.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Diálogo de recarga tipo PagoBox: monto + código único de orden.
class DialogoRecarga extends StatefulWidget {
  const DialogoRecarga({super.key});

  @override
  State<DialogoRecarga> createState() => _DialogoRecargaState();
}

class _DialogoRecargaState extends State<DialogoRecarga> {
  final GlobalKey<FormState> _claveFormulario = GlobalKey<FormState>();
  final TextEditingController _controladorMonto = TextEditingController();
  late final String _codigoOrden;

  @override
  void initState() {
    super.initState();
    final int numero =
        1000 + DateTime.now().millisecondsSinceEpoch.remainder(9000);
    _codigoOrden = 'SIM-$numero';
  }

  @override
  void dispose() {
    _controladorMonto.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (_claveFormulario.currentState?.validate() != true) {
      return;
    }
    final double monto = parsearMonto(_controladorMonto.text)!;
    Navigator.of(context).pop((monto: monto, codigo: _codigoOrden));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;

    return AlertDialog(
      title: const Text('Recargar saldo'),
      // `scrollable` evita que el teclado tape el campo en horizontal.
      scrollable: true,
      content: Form(
        key: _claveFormulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Genera una orden, transfiere el monto a la cuenta del proyecto '
              'e incluye el código en el concepto. El worker conciliará la '
              'notificación oficial del banco.',
              softWrap: true,
              style: textos.bodyMedium?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controladorMonto,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Monto (USD)',
                prefixText: r'$ ',
                helperText: 'Entre \$1.00 y \$500.00',
              ),
              validator: (valor) {
                if (parsearMonto(valor ?? '') == null) {
                  return 'Ingresa un monto entre \$1.00 y \$500.00';
                }
                return null;
              },
              onFieldSubmitted: (_) => _confirmar(),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: esquema.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Código único de orden',
                    softWrap: true,
                    style: textos.labelMedium?.copyWith(
                      color: esquema.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _codigoOrden,
                    softWrap: true,
                    style: textos.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _confirmar, child: const Text('Generar orden')),
      ],
    );
  }
}
