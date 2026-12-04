import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/fiscalizacion.dart';
import '../../util/formato.dart';
import '../../widgets/vista_asincrona.dart';
import 'pantalla_resultado_verificacion.dart';

/// Pantalla 13 del PDF — Búsqueda manual y sin conexión
/// (`GET /fiscalizacion/consulta?codigo_impreso=` o `?placa=`).
///
/// Sin conexión no hay estado que mostrar: la consulta queda pendiente, se
/// reintenta sola cada 15 s y se avisa que no se registre una novedad.
class PantallaBusquedaManual extends ConsumerStatefulWidget {
  const PantallaBusquedaManual({super.key});

  @override
  ConsumerState<PantallaBusquedaManual> createState() =>
      _PantallaBusquedaManualState();
}

enum _TipoBusqueda { codigo, placa }

class _PantallaBusquedaManualState
    extends ConsumerState<PantallaBusquedaManual> {
  final TextEditingController _texto = TextEditingController();
  _TipoBusqueda _tipo = _TipoBusqueda.codigo;
  bool _consultando = false;
  String? _error;

  /// Valor que no se pudo consultar por falta de red.
  ({_TipoBusqueda tipo, String valor})? _pendiente;
  Timer? _reintento;

  @override
  void dispose() {
    _texto.dispose();
    _reintento?.cancel();
    super.dispose();
  }

  String? _normalizar() => _tipo == _TipoBusqueda.codigo
      ? normalizarCodigoImpreso(_texto.text)
      : normalizarPlaca(_texto.text);

  Future<void> _consultar() async {
    final String? valor = _normalizar();
    if (valor == null) {
      setState(
        () => _error = _tipo == _TipoBusqueda.codigo
            ? 'El código tiene el formato LJ-XXXX-XXXX.'
            : 'La placa tiene el formato ABC-1234.',
      );
      return;
    }
    await _enviar((tipo: _tipo, valor: valor));
  }

  Future<void> _enviar(({_TipoBusqueda tipo, String valor}) busqueda) async {
    setState(() {
      _consultando = true;
      _error = null;
    });
    try {
      final ConsultaFiscal consulta = await ref
          .read(apiProvider)
          .consultarVehiculo(
            codigoImpreso: busqueda.tipo == _TipoBusqueda.codigo
                ? busqueda.valor
                : null,
            placa: busqueda.tipo == _TipoBusqueda.placa ? busqueda.valor : null,
          );
      _reintento?.cancel();
      if (!mounted) {
        return;
      }
      setState(() => _pendiente = null);
      final bool? siguiente = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => PantallaResultadoVerificacion(consulta: consulta),
        ),
      );
      if (siguiente ?? false) {
        _texto.clear();
      }
    } on ErrorApi catch (error) {
      if (!mounted) {
        return;
      }
      if (error.sinConexion) {
        setState(() => _pendiente = busqueda);
        _reintento ??= Timer.periodic(const Duration(seconds: 15), (_) {
          final ({_TipoBusqueda tipo, String valor})? pendiente = _pendiente;
          if (pendiente != null && !_consultando) {
            _enviar(pendiente);
          }
        });
      } else {
        setState(() => _error = mensajeDeError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _consultando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final ({_TipoBusqueda tipo, String valor})? pendiente = _pendiente;

    return Scaffold(
      appBar: AppBar(title: const Text('Búsqueda manual')),
      body: SafeArea(
        child: CuerpoPantalla(
          anchoMaximo: 560,
          children: <Widget>[
            if (pendiente != null) ...<Widget>[
              Card(
                color: esquema.tertiaryContainer,
                child: ListTile(
                  leading: Icon(
                    Icons.cloud_off_outlined,
                    color: esquema.onTertiaryContainer,
                  ),
                  title: Text(
                    'Sin conexión con el servidor municipal',
                    style: TextStyle(color: esquema.onTertiaryContainer),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Si el sticker no se puede leer, ingresa el código impreso o la '
              'placa del vehículo.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<_TipoBusqueda>(
              segments: const <ButtonSegment<_TipoBusqueda>>[
                ButtonSegment<_TipoBusqueda>(
                  value: _TipoBusqueda.codigo,
                  label: Text('Código del sticker'),
                ),
                ButtonSegment<_TipoBusqueda>(
                  value: _TipoBusqueda.placa,
                  label: Text('Placa'),
                ),
              ],
              selected: <_TipoBusqueda>{_tipo},
              onSelectionChanged: (s) => setState(() {
                _tipo = s.first;
                _error = null;
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('campo-busqueda'),
              controller: _texto,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _consultar(),
              decoration: InputDecoration(
                labelText: _tipo == _TipoBusqueda.codigo
                    ? 'Código impreso'
                    : 'Placa',
                hintText: _tipo == _TipoBusqueda.codigo
                    ? 'LJ-7F3K-92QD'
                    : 'PBA-4471',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('boton-consultar'),
              onPressed: _consultando ? null : _consultar,
              child: _consultando
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Consultar estado'),
            ),
            if (pendiente != null) ...<Widget>[
              const SizedBox(height: 20),
              Card(
                key: const Key('verificacion-pendiente'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: <Widget>[
                      Icon(Icons.sync, size: 40, color: esquema.primary),
                      const SizedBox(height: 8),
                      Text(
                        'Verificación pendiente',
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No pudimos confirmar el estado de ${pendiente.valor}. '
                        'No registres una novedad hasta que vuelva la conexión.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Reintentando automáticamente…',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                      TextButton(
                        onPressed: _consultando
                            ? null
                            : () => _enviar(pendiente),
                        child: const Text('Reintentar ahora'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
