import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/vehiculo.dart';
import '../../servicios/lector_nfc.dart';
import '../../tema/tema_app.dart';
import '../../util/formato.dart';
import '../../widgets/simert_ui.dart';

/// Pantalla 2 del PDF — Vincular vehículo (RF-01).
///
/// Paso 1: `POST /vehiculos`. Paso 2: una sola lectura del sticker entrega
/// `uid` y `codigo_impreso` (NDEF) → `POST /vehiculos/{id}/nfc`. Paso 3:
/// listo. El contrato no permite vincular escribiendo el código a mano, así
/// que no se ofrece "Ingresar el código impreso".
class PantallaVincularVehiculo extends ConsumerStatefulWidget {
  const PantallaVincularVehiculo({super.key, this.vehiculoExistente});

  /// Si el vehículo ya existe (sin sticker activo) se empieza en el paso 2.
  final Vehiculo? vehiculoExistente;

  @override
  ConsumerState<PantallaVincularVehiculo> createState() =>
      _PantallaVincularVehiculoState();
}

class _PantallaVincularVehiculoState
    extends ConsumerState<PantallaVincularVehiculo> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _placa = TextEditingController();
  final TextEditingController _marca = TextEditingController();
  final TextEditingController _modelo = TextEditingController();
  final TextEditingController _anio = TextEditingController();
  final TextEditingController _color = TextEditingController();

  late int _paso = widget.vehiculoExistente == null ? 1 : 2;
  late Vehiculo? _vehiculo = widget.vehiculoExistente;
  NfcVinculo? _vinculo;
  bool _trabajando = false;
  String? _error;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _placa,
      _marca,
      _modelo,
      _anio,
      _color,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _registrarVehiculo() async {
    if (_formulario.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _trabajando = true;
      _error = null;
    });
    try {
      final Vehiculo vehiculo = await ref
          .read(apiProvider)
          .crearVehiculo(
            VehiculoCrear(
              placa: normalizarPlaca(_placa.text)!,
              marca: _marca.text.trim(),
              modelo: _modelo.text.trim(),
              anio: int.tryParse(_anio.text.trim()),
              color: _color.text.trim(),
            ),
          );
      ref.invalidate(vehiculosProvider);
      setState(() {
        _vehiculo = vehiculo;
        _paso = 2;
      });
    } on ErrorApi catch (error) {
      setState(() => _error = error.mensaje);
    } finally {
      if (mounted) {
        setState(() => _trabajando = false);
      }
    }
  }

  Future<void> _escanear() async {
    final Vehiculo vehiculo = _vehiculo!;
    setState(() {
      _trabajando = true;
      _error = null;
    });
    try {
      final LecturaSticker lectura = await ref
          .read(lectorNfcProvider)
          .leerSticker();
      await vibrar();
      final String? codigo = lectura.codigoImpreso;
      if (codigo == null) {
        throw const ErrorNfc(
          'El sticker no trae el código LJ-XXXX-XXXX grabado. Pide uno nuevo '
          'en la Dirección de Tránsito.',
        );
      }
      final NfcVinculo vinculo = await ref
          .read(apiProvider)
          .vincularNfc(
            vehiculoId: vehiculo.id,
            uid: lectura.uid,
            codigoImpreso: codigo,
          );
      ref
        ..invalidate(vehiculosProvider)
        ..read(vehiculoElegidoProvider.notifier).seleccionar(vehiculo.id);
      setState(() {
        _vinculo = vinculo;
        _paso = 3;
      });
    } on ErrorNfc catch (error) {
      setState(() => _error = error.mensaje);
    } on ErrorApi catch (error) {
      setState(() => _error = error.mensaje);
    } finally {
      if (mounted) {
        setState(() => _trabajando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return PantallaSimert(
      cabecera: CabeceraSimert(
        titulo: 'Vincular vehículo',
        alVolver: () => Navigator.of(context).maybePop(),
      ),
      pie: <Widget>[
        switch (_paso) {
          1 => FilledButton(
            key: const Key('boton-registrar-vehiculo'),
            onPressed: _trabajando ? null : _registrarVehiculo,
            child: _trabajando
                ? const CargandoBoton()
                : const Text('Continuar'),
          ),
          2 => FilledButton.icon(
            key: const Key('boton-escanear-sticker'),
            onPressed: _trabajando ? null : _escanear,
            icon: const Icon(Icons.contactless_outlined),
            label: Text(_trabajando ? 'Leyendo sticker…' : 'Escanear sticker'),
          ),
          _ => FilledButton(
            onPressed: () =>
                irAPestanaConductor(context, ref, PestanaConductor.inicio),
            child: const Text('Ir al inicio'),
          ),
        },
      ],
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int i = 1; i <= 3; i++) ...<Widget>[
              if (i > 1) const SizedBox(width: 8),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= _paso ? marca.rojo : marca.borde,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          switch (_paso) {
            1 => 'Paso 1 de 3 · Datos del vehículo',
            2 => 'Paso 2 de 3 · Registra tu sticker',
            _ => 'Paso 3 de 3 · Listo',
          },
          style: tema.textTheme.bodyMedium?.copyWith(color: marca.textoSuave),
        ),
        const SizedBox(height: 16),
        if (_paso == 1) _formularioVehiculo(),
        if (_paso == 2) _pasoSticker(tema, marca),
        if (_paso == 3) _pasoListo(tema, marca),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 14),
          AvisoSimert(
            icono: Icons.error_outline,
            conBorde: true,
            child: Text(_error!, key: const Key('error-vincular')),
          ),
        ],
      ],
    );
  }

  Widget _formularioVehiculo() {
    return TarjetaSimert(
      child: Form(
        key: _formulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const EtiquetaCampo('Placa del vehículo'),
            TextFormField(
              key: const Key('campo-placa'),
              controller: _placa,
              textCapitalization: TextCapitalization.characters,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                letterSpacing: 2,
              ),
              decoration: const InputDecoration(hintText: 'ABC-1234'),
              validator: (v) => normalizarPlaca(v ?? '') == null
                  ? 'Formato ABC-1234 (ABC-123 para motos).'
                  : null,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const EtiquetaCampo('Marca'),
                      TextFormField(
                        key: const Key('campo-marca'),
                        controller: _marca,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Chevrolet',
                        ),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Obligatorio' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const EtiquetaCampo('Modelo'),
                      TextFormField(
                        key: const Key('campo-modelo'),
                        controller: _modelo,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(hintText: 'Aveo'),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Obligatorio' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const EtiquetaCampo('Año (opcional)'),
                      TextFormField(
                        controller: _anio,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '2019'),
                        validator: (v) {
                          if ((v ?? '').trim().isEmpty) {
                            return null;
                          }
                          final int? anio = int.tryParse(v!.trim());
                          return anio == null || anio < 1950 || anio > 2100
                              ? 'Año no válido'
                              : null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const EtiquetaCampo('Color'),
                      TextFormField(
                        controller: _color,
                        maxLength: 30,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Plateado',
                          counterText: '',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pasoSticker(ThemeData tema, SimertMarca marca) {
    final Vehiculo vehiculo = _vehiculo!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TarjetaSimert(
          child: Row(
            children: <Widget>[
              const IconoCuadrado(icono: Icons.directions_car_filled_outlined),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vehiculo.placa,
                      style: tema.textTheme.titleLarge?.copyWith(
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      vehiculo.descripcion,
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
        const SizedBox(height: 14),
        TarjetaSimert(
          relleno: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          child: Column(
            children: <Widget>[
              PulsoSimert(
                icono: Icons.phonelink_ring_outlined,
                tamano: 150,
                bordePunteado: !_trabajando,
                animar: _trabajando,
                colorIcono: marca.rojo,
              ),
              const SizedBox(height: 18),
              Text(
                _trabajando
                    ? 'Leyendo sticker…'
                    : 'Acerca tu teléfono al sticker',
                textAlign: TextAlign.center,
                style: tema.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'El sticker NFC va pegado en el parabrisas. Es el '
                'identificador único de tu auto y se escanea solo esta vez.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: marca.textoSuave,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pasoListo(ThemeData tema, SimertMarca marca) {
    return TarjetaSimert(
      relleno: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        children: <Widget>[
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: marca.verde,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 60, color: marca.sobreVerde),
          ),
          const SizedBox(height: 16),
          Text(
            '¡Vehículo vinculado!',
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          PlacaVehiculo(placa: _vehiculo!.placa),
          const SizedBox(height: 12),
          Text(
            'Sticker ${_vinculo!.codigoImpreso} activo.\n'
            'Desde ahora parqueas solo con tu ubicación, sin volver a '
            'escanear.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(color: marca.textoSuave),
          ),
        ],
      ),
    );
  }
}
