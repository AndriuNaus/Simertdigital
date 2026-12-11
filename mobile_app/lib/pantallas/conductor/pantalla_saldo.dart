import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../modelos/billetera.dart';
import '../../modelos/json.dart';
import '../../util/formato.dart';
import '../../widgets/vista_asincrona.dart';

/// Montos rápidos de recarga (centavos).
const List<int> montosRapidosCentavos = <int>[100, 200, 500, 1000];

/// Pantalla 8 del PDF — Saldo, recarga e historial.
///
/// El PDF dice "recarga simulada"; el contrato usa órdenes `SIM-XXXX`
/// (`POST /billetera/recargas`) que se acreditan cuando el worker concilia
/// el correo del banco. El código lo genera el servidor.
class PantallaSaldo extends ConsumerStatefulWidget {
  const PantallaSaldo({super.key});

  @override
  ConsumerState<PantallaSaldo> createState() => _PantallaSaldoState();
}

class _PantallaSaldoState extends ConsumerState<PantallaSaldo> {
  final TextEditingController _otroMonto = TextEditingController();
  int? _montoCentavos = 500;
  bool _generando = false;
  OrdenRecarga? _orden;
  Timer? _sondeo;

  @override
  void dispose() {
    _otroMonto.dispose();
    _sondeo?.cancel();
    super.dispose();
  }

  Future<void> _generarOrden() async {
    final int? monto = _montoCentavos;
    if (monto == null) {
      mostrarMensaje(context, AppLocalizations.of(context).saldoMontoInvalido);
      return;
    }
    setState(() => _generando = true);
    try {
      final OrdenRecarga orden = await ref
          .read(apiProvider)
          .crearOrdenRecarga(monto);
      setState(() => _orden = orden);
      _iniciarSondeo();
    } on ErrorApi catch (error) {
      if (mounted) {
        mostrarMensaje(context, mensajeDeError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _generando = false);
      }
    }
  }

  /// Consulta la orden cada 30 s mientras siga `PENDIENTE`.
  void _iniciarSondeo() {
    _sondeo?.cancel();
    _sondeo = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _actualizarOrden(),
    );
  }

  Future<void> _actualizarOrden() async {
    final OrdenRecarga? orden = _orden;
    if (orden == null) {
      return;
    }
    try {
      final OrdenRecarga nueva = await ref
          .read(apiProvider)
          .obtenerOrdenRecarga(orden.id);
      if (!mounted) {
        return;
      }
      setState(() => _orden = nueva);
      if (nueva.estado != EstadoOrden.pendiente) {
        _sondeo?.cancel();
        if (nueva.estado == EstadoOrden.pagada) {
          ref.invalidate(billeteraProvider);
          mostrarMensaje(
            context,
            AppLocalizations.of(context).saldoRecargaAcreditada(
              nueva.codigo,
              formatoMoneda(nueva.montoCentavos),
            ),
          );
        }
      }
    } on ErrorApi {
      // Se reintenta en el siguiente ciclo.
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final AsyncValue<Billetera> billetera = ref.watch(billeteraProvider);
    final OrdenRecarga? orden = _orden;

    return CuerpoPantalla(
      alRefrescar: () async {
        ref.invalidate(billeteraProvider);
        await esperarSinError(ref.read(billeteraProvider.future));
      },
      children: <Widget>[
        Card(
          color: esquema.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.saldoVirtualDisponible,
                  style: tema.textTheme.labelLarge?.copyWith(
                    color: esquema.onPrimaryContainer,
                  ),
                ),
                Text(
                  switch (billetera) {
                    AsyncData<Billetera>(:final Billetera value) =>
                      formatoMoneda(value.saldoCentavos),
                    AsyncError<Billetera>() => '—',
                    _ => '…',
                  },
                  key: const Key('saldo-billetera'),
                  style: tema.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: esquema.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (orden != null)
          _TarjetaOrden(orden: orden, alActualizar: _actualizarOrden)
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l.saldoRecargarSaldo,
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final int monto in montosRapidosCentavos)
                        ChoiceChip(
                          label: Text(formatoMoneda(monto)),
                          selected:
                              _montoCentavos == monto &&
                              _otroMonto.text.isEmpty,
                          onSelected: (_) => setState(() {
                            _otroMonto.clear();
                            _montoCentavos = monto;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('campo-otro-monto'),
                    controller: _otroMonto,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l.saldoOtroMonto,
                      prefixText: r'$ ',
                      helperText: l.saldoRangoMonto,
                    ),
                    onChanged: (texto) => setState(
                      () => _montoCentavos = texto.isEmpty
                          ? null
                          : parsearMontoCentavos(texto),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('boton-generar-orden'),
                    onPressed: _generando || _montoCentavos == null
                        ? null
                        : _generarOrden,
                    icon: const Icon(Icons.add_card),
                    label: Text(
                      _montoCentavos == null
                          ? l.saldoGenerarOrden
                          : l.saldoGenerarOrdenDe(
                              formatoMoneda(_montoCentavos!),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.saldoInstruccionesTransferencia,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: esquema.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l.saldoHistorial,
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PantallaHistorialMovimientos(),
                ),
              ),
              child: Text(l.saldoVerTodo),
            ),
          ],
        ),
        VistaAsincrona<Billetera>(
          valor: billetera,
          alReintentar: () => ref.invalidate(billeteraProvider),
          datos: (datos) => datos.ultimosMovimientos.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l.saldoSinMovimientos),
                )
              : Card(
                  child: Column(
                    children: <Widget>[
                      for (
                        int i = 0;
                        i < datos.ultimosMovimientos.length;
                        i++
                      ) ...<Widget>[
                        if (i > 0) const Divider(),
                        FilaMovimiento(movimiento: datos.ultimosMovimientos[i]),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _TarjetaOrden extends StatelessWidget {
  const _TarjetaOrden({required this.orden, required this.alActualizar});

  final OrdenRecarga orden;
  final Future<void> Function() alActualizar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final String estado = switch (orden.estado) {
      EstadoOrden.pendiente => l.saldoOrdenPendiente,
      EstadoOrden.pagada => l.saldoOrdenAcreditada,
      EstadoOrden.expirada => l.saldoOrdenExpirada,
      EstadoOrden.anulada => l.saldoOrdenAnulada,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l.saldoOrdenTitulo(estado),
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: esquema.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l.saldoCodigoConcepto,
                          style: tema.textTheme.labelMedium,
                        ),
                        Text(
                          orden.codigo,
                          key: const Key('codigo-orden'),
                          style: tema.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.saldoCopiarCodigo,
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: orden.codigo));
                      mostrarMensaje(context, l.saldoCodigoCopiado);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l.saldoOrdenMontoVence(
                formatoMoneda(orden.montoCentavos),
                formatoFechaCorta(orden.expiraEn, ahora: DateTime.now()),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: alActualizar,
              icon: const Icon(Icons.refresh),
              label: Text(l.saldoActualizarEstado),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila del historial de la billetera.
class FilaMovimiento extends StatelessWidget {
  const FilaMovimiento({super.key, required this.movimiento});

  final MovimientoBilletera movimiento;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final String detalle = <String>[
      formatoFechaCorta(movimiento.creadoEn, ahora: DateTime.now()),
      if (movimiento.referencia != null) movimiento.referencia!,
    ].join(' · ');
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: movimiento.esCredito
            ? esquema.primaryContainer
            : esquema.surfaceContainerHighest,
        foregroundColor: movimiento.esCredito
            ? esquema.onPrimaryContainer
            : esquema.onSurfaceVariant,
        child: Icon(movimiento.esCredito ? Icons.south_west : Icons.north_east),
      ),
      title: Text(movimiento.concepto.etiqueta),
      subtitle: Text(detalle),
      trailing: Text(
        '${movimiento.esCredito ? '+' : '-'}'
        '${formatoMoneda(movimiento.montoCentavos)}',
        style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Historial completo paginado (`GET /billetera/movimientos`).
class PantallaHistorialMovimientos extends ConsumerStatefulWidget {
  const PantallaHistorialMovimientos({super.key});

  @override
  ConsumerState<PantallaHistorialMovimientos> createState() =>
      _PantallaHistorialMovimientosState();
}

class _PantallaHistorialMovimientosState
    extends ConsumerState<PantallaHistorialMovimientos> {
  final List<MovimientoBilletera> _items = <MovimientoBilletera>[];
  String? _cursor;
  bool _cargando = false;
  bool _fin = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    if (_cargando || _fin) {
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final Pagina<MovimientoBilletera> pagina = await ref
          .read(apiProvider)
          .listarMovimientos(cursor: _cursor);
      setState(() {
        _items.addAll(pagina.items);
        _cursor = pagina.siguienteCursor;
        _fin = !pagina.hayMas;
      });
    } on ErrorApi catch (error) {
      setState(() => _error = error);
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.saldoHistorialMovimientos)),
      body: SafeArea(
        child: CuerpoPantalla(
          children: <Widget>[
            for (final MovimientoBilletera m in _items)
              FilaMovimiento(movimiento: m),
            if (_error != null)
              TarjetaError(error: _error!, alReintentar: _cargar),
            if (_cargando)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!_fin)
              TextButton(onPressed: _cargar, child: Text(l.saldoCargarMas)),
            if (_fin && _items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.saldoSinMovimientos),
              ),
          ],
        ),
      ),
    );
  }
}
