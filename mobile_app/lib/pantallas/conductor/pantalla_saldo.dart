import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../modelos/billetera.dart';
import '../../modelos/json.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import '../../widgets/vista_asincrona.dart';

/// Montos rápidos de recarga (centavos).
const List<int> montosRapidosCentavos = <int>[100, 200, 500, 1000];

/// Pantalla 8 del PDF — Saldo, recarga e historial.
///
/// El contrato usa órdenes `SIM-XXXX` (`POST /billetera/recargas`) que se
/// acreditan cuando el worker concilia el correo del banco. El código lo
/// genera el servidor. En modo demo la conciliación se simula.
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
    FocusScope.of(context).unfocus();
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

  /// Consulta la orden mientras siga `PENDIENTE` (30 s; 3 s en modo demo).
  void _iniciarSondeo() {
    _sondeo?.cancel();
    final bool demo = ref.read(modoDemoProvider);
    _sondeo = Timer.periodic(
      Duration(seconds: demo ? 3 : 30),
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
          await vibrar();
          if (mounted) {
            mostrarMensaje(
              context,
              AppLocalizations.of(context).saldoRecargaAcreditada(
                nueva.codigo,
                formatoMoneda(nueva.montoCentavos),
              ),
            );
          }
        }
      }
    } on ErrorApi {
      // Se reintenta en el siguiente ciclo.
    }
  }

  void _nuevaRecarga() {
    _sondeo?.cancel();
    setState(() => _orden = null);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AsyncValue<Billetera> billetera = ref.watch(billeteraProvider);
    final OrdenRecarga? orden = _orden;
    final bool demo = ref.watch(modoDemoProvider);
    final AppLocalizations l = AppLocalizations.of(context);

    return LienzoSimert(
      cabeceraFija: false,
      respetarInferior: false,
      alRefrescar: () async {
        ref.invalidate(billeteraProvider);
        await esperarSinError(ref.read(billeteraProvider.future));
      },
      cabecera: CabeceraSimert(
        titulo: l.saldoTitulo,
        debajo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l.saldoVirtualDisponible,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: marca.sobreCabeceraSuave,
              ),
            ),
            Text(
              switch (billetera) {
                AsyncData<Billetera>(:final Billetera value) => formatoMoneda(
                  value.saldoCentavos,
                ),
                AsyncError<Billetera>() => '—',
                _ => '…',
              },
              key: const Key('saldo-billetera'),
              style: tema.textTheme.displaySmall?.copyWith(
                color: marca.sobreCabecera,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      children: <Widget>[
        if (orden != null)
          _TarjetaOrden(
            orden: orden,
            demo: demo,
            alActualizar: _actualizarOrden,
            alNueva: _nuevaRecarga,
          )
        else ...<Widget>[
          TituloSeccion(titulo: l.saldoRecargarSaldo),
          LayoutBuilder(
            builder: (context, restricciones) {
              final double minimo = MediaQuery.textScalerOf(
                context,
              ).scale(78);
              final int columnas = restricciones.maxWidth / 4 >= minimo ? 4 : 2;
              final double ancho =
                  (restricciones.maxWidth - (columnas - 1) * 8) / columnas;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final int monto in montosRapidosCentavos)
                    SizedBox(
                      width: ancho,
                      child: _MontoRapido(
                        monto: monto,
                        seleccionado:
                            _montoCentavos == monto && _otroMonto.text.isEmpty,
                        alTocar: () => setState(() {
                          _otroMonto.clear();
                          _montoCentavos = monto;
                        }),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('campo-otro-monto'),
            controller: _otroMonto,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: InputDecoration(
              hintText: l.saldoOtroMonto,
              prefixText: r'$ ',
              helperText: l.saldoRangoMonto,
            ),
            onChanged: (texto) => setState(
              () => _montoCentavos = texto.isEmpty
                  ? null
                  : parsearMontoCentavos(texto),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('boton-generar-orden'),
            style: EstilosBoton.amarillo(context),
            onPressed: _generando || _montoCentavos == null
                ? null
                : _generarOrden,
            child: _generando
                ? CargandoBoton(color: marca.sobreAmarillo)
                : Text(
                    _montoCentavos == null
                        ? l.inicioRecargar
                        : l.saldoRecargarMonto(formatoMoneda(_montoCentavos!)),
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            demo
                ? l.saldoDemoAyuda
                : l.saldoInstruccionesTransferencia,
            textAlign: TextAlign.center,
            style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
          ),
        ],
        const SizedBox(height: 22),
        TituloSeccion(
          titulo: l.saldoHistorial,
          accion: l.saldoVerTodo,
          alAccion: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PantallaHistorialMovimientos(),
            ),
          ),
        ),
        VistaAsincrona<Billetera>(
          valor: billetera,
          alReintentar: () => ref.invalidate(billeteraProvider),
          datos: (datos) => datos.ultimosMovimientos.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l.saldoSinMovimientos,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: marca.textoSuave),
                  ),
                )
              : TarjetaSimert(
                  relleno: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: <Widget>[
                      for (
                        int i = 0;
                        i < datos.ultimosMovimientos.length;
                        i++
                      ) ...<Widget>[
                        if (i > 0) const Divider(indent: 12, endIndent: 12),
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

class _MontoRapido extends StatelessWidget {
  const _MontoRapido({
    required this.monto,
    required this.seleccionado,
    required this.alTocar,
  });

  final int monto;
  final bool seleccionado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return Semantics(
      button: true,
      selected: seleccionado,
      child: TarjetaSimert(
        destacada: seleccionado,
        color: seleccionado ? marca.rosa : null,
        relleno: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        alTocar: alTocar,
        child: Text(
          formatoMoneda(monto),
          textAlign: TextAlign.center,
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: seleccionado
                ? (tema.brightness == Brightness.dark
                      ? tema.colorScheme.primary
                      : marca.rojo)
                : null,
          ),
        ),
      ),
    );
  }
}

class _TarjetaOrden extends StatelessWidget {
  const _TarjetaOrden({
    required this.orden,
    required this.demo,
    required this.alActualizar,
    required this.alNueva,
  });

  final OrdenRecarga orden;
  final bool demo;
  final Future<void> Function() alActualizar;
  final VoidCallback alNueva;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AppLocalizations l = AppLocalizations.of(context);
    final bool pagada = orden.estado == EstadoOrden.pagada;
    final String estado = switch (orden.estado) {
      EstadoOrden.pendiente => l.saldoOrdenPendiente,
      EstadoOrden.pagada => l.saldoOrdenAcreditada,
      EstadoOrden.expirada => l.saldoOrdenExpirada,
      EstadoOrden.anulada => l.saldoOrdenAnulada,
    };
    return TarjetaSimert(
      destacada: !pagada,
      colorBorde: pagada ? marca.verde : null,
      relleno: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l.saldoOrdenTitulo(estado),
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: pagada ? marca.verdeTexto : null,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            decoration: BoxDecoration(
              color: marca.tarjetaSuave,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l.saldoCodigoConcepto,
                        style: tema.textTheme.labelMedium?.copyWith(
                          color: marca.textoSuave,
                        ),
                      ),
                      Text(
                        orden.codigo,
                        key: const Key('codigo-orden'),
                        style: tema.textTheme.headlineSmall?.copyWith(
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l.saldoCopiarCodigo,
                  icon: const Icon(Icons.copy_rounded),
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
            style: tema.textTheme.bodyMedium,
          ),
          if (orden.estado == EstadoOrden.pendiente) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              demo
                  ? l.saldoSimulandoBanco
                  : l.saldoEsperandoBanco,
              style: tema.textTheme.bodySmall?.copyWith(
                color: marca.textoSuave,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: alActualizar,
              icon: const Icon(Icons.refresh),
              label: Text(l.saldoActualizarEstado),
            ),
          ] else ...<Widget>[
            const SizedBox(height: 12),
            FilledButton(
              style: EstilosBoton.amarillo(context),
              onPressed: alNueva,
              child: Text(l.saldoOtraRecarga),
            ),
          ],
        ],
      ),
    );
  }
}

/// Fila del historial de la billetera (letra de zona o "+" de recarga).
class FilaMovimiento extends StatelessWidget {
  const FilaMovimiento({super.key, required this.movimiento});

  final MovimientoBilletera movimiento;

  /// "Zona A · LBC-1234" → "A".
  String? get _zona {
    final RegExpMatch? m = RegExp(
      r'^Zona ([A-Z])',
    ).firstMatch(movimiento.referencia ?? '');
    return m?.group(1);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final String? zona = _zona;
    final bool recarga = movimiento.concepto == ConceptoMovimiento.recarga;
    final String titulo =
        zona != null && movimiento.concepto != ConceptoMovimiento.recarga
        ? '${movimiento.concepto.etiqueta} · Zona $zona'
        : movimiento.concepto.etiqueta;
    final String detalle = <String>[
      formatoFechaCorta(movimiento.creadoEn, ahora: DateTime.now()),
      if (recarga && movimiento.referencia != null) movimiento.referencia!,
    ].join(' · ');

    final Widget avatar = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: recarga
            ? marca.aviso
            : zona == 'B'
            ? tema.colorScheme.surfaceContainerHigh
            : marca.rosa,
        borderRadius: BorderRadius.circular(10),
      ),
      child: recarga
          ? Icon(Icons.add, color: marca.sobreAviso)
          : Text(
              zona ?? (movimiento.esCredito ? '↩' : 'P'),
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: zona == 'B' ? tema.colorScheme.onSurface : marca.sobreRosa,
              ),
            ),
    );

    return ListTile(
      leading: avatar,
      title: Text(
        titulo,
        style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        detalle,
        style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
      ),
      trailing: Text(
        '${movimiento.esCredito ? '+' : '−'}'
        '${formatoMoneda(movimiento.montoCentavos)}',
        style: tema.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: movimiento.esCredito ? marca.verdeTexto : null,
        ),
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
    return PantallaSimert(
      cabecera: CabeceraSimert(
        titulo: l.saldoHistorialMovimientos,
        alVolver: () => Navigator.of(context).maybePop(),
      ),
      children: <Widget>[
        if (_items.isNotEmpty)
          TarjetaSimert(
            relleno: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < _items.length; i++) ...<Widget>[
                  if (i > 0) const Divider(indent: 12, endIndent: 12),
                  FilaMovimiento(movimiento: _items[i]),
                ],
              ],
            ),
          ),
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
    );
  }
}
