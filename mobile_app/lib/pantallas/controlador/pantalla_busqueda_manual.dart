import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/fiscalizacion.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';
import 'pantalla_boleta_sin_registro.dart';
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

  /// Placa que la API no conoce: se puede emitir boleta por no registro
  /// (Res. 33-A-2025, Art. 15) aunque el vehículo no esté en SIMERT.
  String? _placaDesconocida;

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
    FocusScope.of(context).unfocus();
    await _enviar((tipo: _tipo, valor: valor));
  }

  Future<void> _enviar(({_TipoBusqueda tipo, String valor}) busqueda) async {
    setState(() {
      _consultando = true;
      _error = null;
      _placaDesconocida = null;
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
      _reintento = null;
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
        setState(() {
          _error = mensajeDeError(error);
          if (error.estadoHttp == 404 && busqueda.tipo == _TipoBusqueda.placa) {
            _placaDesconocida = busqueda.valor;
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() => _consultando = false);
      }
    }
  }

  Future<void> _emitirSinRegistro(String placa) async {
    final bool? siguiente = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PantallaBoletaSinRegistro(placa: placa),
      ),
    );
    if ((siguiente ?? false) && mounted) {
      _texto.clear();
      setState(() {
        _placaDesconocida = null;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final ({_TipoBusqueda tipo, String valor})? pendiente = _pendiente;
    final bool esCodigo = _tipo == _TipoBusqueda.codigo;

    return Scaffold(
      body: LienzoSimert(
        cabecera: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CabeceraSimert(
              titulo: 'Búsqueda manual',
              color: marca.cabeceraControlador,
              alVolver: () => Navigator.of(context).maybePop(),
            ),
            if (pendiente != null)
              Container(
                color: marca.aviso,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.cloud_off_outlined, color: marca.sobreAviso),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sin conexión con el servidor municipal',
                        style: tema.textTheme.titleSmall?.copyWith(
                          color: marca.sobreAviso,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        children: <Widget>[
          Text(
            'Si el sticker no se puede leer, ingresa el código impreso o la '
            'placa del vehículo.',
            style: tema.textTheme.bodyMedium?.copyWith(color: marca.textoSuave),
          ),
          const SizedBox(height: 14),
          InterruptorSegmentos<_TipoBusqueda>(
            opciones: const <({_TipoBusqueda valor, String etiqueta})>[
              (valor: _TipoBusqueda.codigo, etiqueta: 'Código del sticker'),
              (valor: _TipoBusqueda.placa, etiqueta: 'Placa'),
            ],
            seleccion: _tipo,
            alCambiar: (tipo) => setState(() {
              _tipo = tipo;
              _error = null;
            }),
          ),
          const SizedBox(height: 14),
          EtiquetaCampo(esCodigo ? 'Código impreso' : 'Placa del vehículo'),
          TextField(
            key: const Key('campo-busqueda'),
            controller: _texto,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _consultar(),
            style: tema.textTheme.titleLarge?.copyWith(letterSpacing: 2),
            decoration: InputDecoration(
              hintText: esCodigo ? 'LJ-7F3K-92QD' : 'PBA-4471',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            key: const Key('boton-consultar'),
            style: EstilosBoton.negro(context),
            onPressed: _consultando ? null : _consultar,
            child: _consultando
                ? const CargandoBoton()
                : const Text('Consultar estado'),
          ),
          if (_placaDesconocida case final String placa) ...<Widget>[
            const SizedBox(height: 20),
            TarjetaSimert(
              key: const Key('placa-desconocida'),
              colorBorde: marca.bordeAviso,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    '$placa no está registrada en SIMERT Digital',
                    style: tema.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Si el vehículo ocupa un espacio tarifado sin registrar la '
                    'ocupación, emite la boleta por no registro (Art. 15).',
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: marca.textoSuave,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('boton-emitir-sin-registro'),
                    onPressed: () => _emitirSinRegistro(placa),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Emitir boleta por no registro'),
                  ),
                ],
              ),
            ),
          ],
          if (pendiente != null) ...<Widget>[
            const SizedBox(height: 20),
            TarjetaSimert(
              key: const Key('verificacion-pendiente'),
              colorBorde: marca.bordeAviso,
              relleno: const EdgeInsets.all(20),
              child: Column(
                children: <Widget>[
                  IconoCuadrado(
                    icono: Icons.sync,
                    tamano: 56,
                    circular: true,
                    fondo: marca.aviso,
                    color: marca.sobreAviso,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Verificación pendiente',
                    style: tema.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No pudimos confirmar el estado de ${pendiente.valor}. '
                    'No registres una novedad hasta que vuelva la conexión.',
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: marca.textoSuave,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Reintentando automáticamente…',
                    style: tema.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: _consultando ? null : () => _enviar(pendiente),
                    child: const Text('Reintentar ahora'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
