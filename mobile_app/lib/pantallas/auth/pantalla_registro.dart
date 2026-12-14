import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../widgets/simert_ui.dart';

/// Registro de conductor (`POST /auth/registro`). Crea la cuenta y su
/// billetera con saldo 0; luego la app pide registrar el vehículo (RF-01).
class PantallaRegistro extends ConsumerStatefulWidget {
  const PantallaRegistro({super.key});

  @override
  ConsumerState<PantallaRegistro> createState() => _PantallaRegistroState();
}

class _PantallaRegistroState extends ConsumerState<PantallaRegistro> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _identificacion = TextEditingController();
  final TextEditingController _nombres = TextEditingController();
  final TextEditingController _apellidos = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  final TextEditingController _confirmacion = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _identificacion,
      _nombres,
      _apellidos,
      _email,
      _contrasena,
      _confirmacion,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _registrar() async {
    if (_formulario.currentState?.validate() != true) {
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref
          .read(sesionProvider.notifier)
          .registrar(
            identificacion: _identificacion.text.trim(),
            nombres: _nombres.text.trim(),
            apellidos: _apellidos.text.trim(),
            email: _email.text.trim(),
            contrasena: _contrasena.text,
          );
      if (mounted) {
        Navigator.of(context).popUntil((ruta) => ruta.isFirst);
      }
    } on ErrorApi catch (error) {
      if (mounted) {
        setState(() => _error = error.mensaje);
      }
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme esquema = Theme.of(context).colorScheme;
    return PantallaSimert(
      cabecera: CabeceraSimert(
        titulo: 'Crear cuenta',
        subtitulo: 'Conductor · SIMERT Digital',
        alVolver: () => Navigator.of(context).maybePop(),
      ),
      pie: <Widget>[
        FilledButton(
          onPressed: _enviando ? null : _registrar,
          child: _enviando
              ? const CargandoBoton()
              : const Text('Crear cuenta'),
        ),
      ],
      children: <Widget>[
        TarjetaSimert(
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
              TextFormField(
                controller: _identificacion,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Cédula'),
                validator: (v) =>
                    RegExp(r'^[0-9]{10,13}$').hasMatch(v?.trim() ?? '')
                    ? null
                    : 'Entre 10 y 13 dígitos.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombres,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Nombres'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Ingresa tus nombres.' : null,
              ),
              const SizedBox(height: 4),
              TextFormField(
                controller: _apellidos,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Apellidos'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Ingresa tus apellidos.' : null,
              ),
              const SizedBox(height: 4),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo (opcional)',
                  helperText: 'Necesario para recuperar tu contraseña.',
                ),
                validator: (v) {
                  final String texto = v?.trim() ?? '';
                  if (texto.isEmpty) {
                    return null;
                  }
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(texto)
                      ? null
                      : 'Correo no válido.';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contrasena,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Contraseña'),
                validator: (v) =>
                    (v ?? '').length >= 8 ? null : 'Mínimo 8 caracteres.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmacion,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Repite la contraseña',
                ),
                validator: (v) => v == _contrasena.text
                    ? null
                    : 'Las contraseñas no coinciden.',
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: esquema.error)),
              ],
            ],
          ),
        ),
        ),
      ],
    );
  }
}
