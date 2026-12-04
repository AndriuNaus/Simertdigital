import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../modelos/vehiculo.dart';
import '../../servicios/lector_nfc.dart';
import '../../util/formato.dart';
import '../../widgets/vista_asincrona.dart';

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
    final ColorScheme esquema = tema.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Vincular vehículo')),
      body: SafeArea(
        child: CuerpoPantalla(
          anchoMaximo: 560,
          children: <Widget>[
            Row(
              children: <Widget>[
                for (int i = 1; i <= 3; i++) ...<Widget>[
                  if (i > 1) const SizedBox(width: 6),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: i <= _paso ? 1 : 0,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              switch (_paso) {
                1 => 'Paso 1 de 3 · Datos del vehículo',
                2 => 'Paso 2 de 3 · Registra tu sticker',
                _ => 'Paso 3 de 3 · Listo',
              },
              style: tema.textTheme.labelLarge?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (_paso == 1) _formularioVehiculo(),
            if (_paso == 2) _pasoSticker(tema),
            if (_paso == 3) _pasoListo(tema),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const Key('error-vincular'),
                style: TextStyle(color: esquema.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _formularioVehiculo() {
    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            key: const Key('campo-placa'),
            controller: _placa,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Placa del vehículo',
              hintText: 'ABC-1234',
            ),
            validator: (v) => normalizarPlaca(v ?? '') == null
                ? 'Formato ABC-1234 (ABC-123 para motos).'
                : null,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  key: const Key('campo-marca'),
                  controller: _marca,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Marca'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Obligatorio' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  key: const Key('campo-modelo'),
                  controller: _modelo,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Modelo'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Obligatorio' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: _anio,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Año (opcional)',
                  ),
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
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _color,
                  maxLength: 30,
                  decoration: const InputDecoration(
                    labelText: 'Color (opcional)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('boton-registrar-vehiculo'),
            onPressed: _trabajando ? null : _registrarVehiculo,
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }

  Widget _pasoSticker(ThemeData tema) {
    final ColorScheme esquema = tema.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: ListTile(
            leading: const Icon(Icons.directions_car_outlined),
            title: Text(_vehiculo!.placa),
            subtitle: Text(_vehiculo!.descripcion),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: <Widget>[
                CircleAvatar(
                  radius: 44,
                  backgroundColor: esquema.primaryContainer,
                  foregroundColor: esquema.onPrimaryContainer,
                  child: _trabajando
                      ? const CircularProgressIndicator()
                      : const Icon(Icons.nfc, size: 44),
                ),
                const SizedBox(height: 16),
                Text(
                  _trabajando
                      ? 'Leyendo sticker…'
                      : 'Acerca tu teléfono al sticker',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'El sticker NFC va pegado en el parabrisas. Es el '
                  'identificador único de tu auto y se escanea solo esta vez.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('boton-escanear-sticker'),
          onPressed: _trabajando ? null : _escanear,
          icon: const Icon(Icons.nfc),
          label: const Text('Escanear sticker'),
        ),
      ],
    );
  }

  Widget _pasoListo(ThemeData tema) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Icon(Icons.check_circle, size: 72, color: tema.colorScheme.primary),
        const SizedBox(height: 12),
        Text(
          '¡Vehículo vinculado!',
          textAlign: TextAlign.center,
          style: tema.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${_vehiculo!.placa} · sticker ${_vinculo!.codigoImpreso}.\n'
          'Desde ahora parqueas solo con tu ubicación, sin volver a escanear.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () =>
              irAPestanaConductor(context, ref, PestanaConductor.inicio),
          child: const Text('Ir al inicio'),
        ),
      ],
    );
  }
}
