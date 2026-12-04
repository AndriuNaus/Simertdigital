import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';

/// "¿Olvidaste tu contraseña?" (`POST /auth/recuperacion` y
/// `POST /auth/recuperacion/confirmar`). La solicitud siempre responde 202,
/// exista o no la cuenta, así que el mensaje no confirma nada.
class DialogoRecuperacion extends ConsumerStatefulWidget {
  const DialogoRecuperacion({super.key});

  @override
  ConsumerState<DialogoRecuperacion> createState() =>
      _DialogoRecuperacionState();
}

class _DialogoRecuperacionState extends ConsumerState<DialogoRecuperacion> {
  final TextEditingController _identificacion = TextEditingController();
  final TextEditingController _token = TextEditingController();
  final TextEditingController _nueva = TextEditingController();
  bool _tieneCodigo = false;
  bool _enviando = false;
  String? _mensaje;
  String? _error;

  @override
  void dispose() {
    _identificacion.dispose();
    _token.dispose();
    _nueva.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      if (_tieneCodigo) {
        if (_token.text.trim().length < 32 || _nueva.text.length < 8) {
          throw const ErrorApi(
            mensaje: 'Pega el código completo y una contraseña de 8 o más.',
          );
        }
        await ref
            .read(apiProvider)
            .confirmarRecuperacion(
              token: _token.text.trim(),
              contrasenaNueva: _nueva.text,
            );
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Contraseña actualizada. Ya puedes ingresar.'),
            ),
          );
        }
        return;
      }
      final String texto = _identificacion.text.trim();
      final bool esCedula = RegExp(r'^[0-9]{10,13}$').hasMatch(texto);
      if (!esCedula && !texto.contains('@')) {
        throw const ErrorApi(mensaje: 'Ingresa tu cédula o tu correo.');
      }
      await ref
          .read(apiProvider)
          .solicitarRecuperacion(
            identificacion: esCedula ? texto : null,
            email: esCedula ? null : texto,
          );
      setState(() {
        _mensaje =
            'Si la cuenta existe y tiene correo, te enviamos un enlace '
            'válido por 30 minutos.';
        _tieneCodigo = true;
      });
    } on ErrorApi catch (error) {
      setState(() => _error = error.mensaje);
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme esquema = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Recuperar contraseña'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_mensaje != null) ...<Widget>[
            Text(_mensaje!),
            const SizedBox(height: 12),
          ],
          if (!_tieneCodigo)
            TextField(
              controller: _identificacion,
              decoration: const InputDecoration(labelText: 'Cédula o correo'),
            )
          else ...<Widget>[
            TextField(
              controller: _token,
              decoration: const InputDecoration(labelText: 'Código del correo'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nueva,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Nueva contraseña'),
            ),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: esquema.error)),
          ],
          TextButton(
            onPressed: () => setState(() => _tieneCodigo = !_tieneCodigo),
            child: Text(
              _tieneCodigo ? 'Pedir un enlace nuevo' : 'Ya tengo el código',
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
        FilledButton(
          onPressed: _enviando ? null : _enviar,
          child: Text(_tieneCodigo ? 'Cambiar contraseña' : 'Enviar enlace'),
        ),
      ],
    );
  }
}
