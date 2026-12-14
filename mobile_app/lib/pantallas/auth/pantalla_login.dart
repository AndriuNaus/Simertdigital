import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../l10n/app_localizations.dart';
import '../../recursos/imagenes.dart';
import '../../estado/proveedores.dart';
import '../../widgets/selector_tema.dart';
import '../../widgets/vista_asincrona.dart';
import '../muestra_tipografica.dart';
import 'dialogo_recuperacion.dart';
import 'pantalla_registro.dart';

/// Pantalla 1 del PDF — Login Conductor / Controlador (`POST /auth/login`).
///
/// El contrato identifica por cédula o RUC (`^[0-9]{10,13}$`), así que el
/// campo es "Cédula" y no "Cédula o correo". La pestaña solo cambia los
/// textos de ayuda: la app enruta según el `rol` que devuelve el servidor.
class PantallaLogin extends ConsumerStatefulWidget {
  const PantallaLogin({super.key});

  @override
  ConsumerState<PantallaLogin> createState() => _PantallaLoginState();
}

enum _PerfilIngreso { conductor, controlador }

class _PantallaLoginState extends ConsumerState<PantallaLogin> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _identificacion = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  _PerfilIngreso _perfil = _PerfilIngreso.conductor;
  bool _ocultar = true;
  bool _enviando = false;
  String? _error;
  int _intentosFallidos = 0;

  @override
  void dispose() {
    _identificacion.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    if (_formulario.currentState?.validate() != true) {
      setState(() => _intentosFallidos++);
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref
          .read(sesionProvider.notifier)
          .iniciarSesion(
            identificacion: _identificacion.text.trim(),
            contrasena: _contrasena.text,
          );
    } on ErrorApi catch (error) {
      if (mounted) {
        setState(() {
          _error = error.mensaje;
          _intentosFallidos++;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;
    final bool esConductor = _perfil == _PerfilIngreso.conductor;
    final AppLocalizations l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.loginMunicipio),
        actions: <Widget>[
          IconButton(
            tooltip: l.muestraTooltip,
            icon: const Icon(Icons.text_fields),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MuestraTipografica(),
              ),
            ),
          ),
          const SelectorTema(),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: CuerpoPantalla(
          anchoMaximo: 480,
          children: <Widget>[
            // Logotipo por clave lógica; la versión depende del modo.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Image.asset(
                Imagenes.logo(tema.brightness),
                height: 56,
                semanticLabel: l.logoSemantica,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l.loginLema,
              style: textos.bodyLarge?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${l.loginFechaHoy(DateTime.now())} · ${l.loginTarifa(0.5)}',
              style: textos.bodyMedium?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formulario,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SegmentedButton<_PerfilIngreso>(
                        segments: <ButtonSegment<_PerfilIngreso>>[
                          ButtonSegment<_PerfilIngreso>(
                            value: _PerfilIngreso.conductor,
                            label: Text(l.perfilConductor),
                            icon: const Icon(Icons.directions_car_outlined),
                          ),
                          ButtonSegment<_PerfilIngreso>(
                            value: _PerfilIngreso.controlador,
                            label: Text(l.perfilControlador),
                            icon: const Icon(Icons.verified_user_outlined),
                          ),
                        ],
                        selected: <_PerfilIngreso>{_perfil},
                        onSelectionChanged: (seleccion) =>
                            setState(() => _perfil = seleccion.first),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const Key('campo-identificacion'),
                        controller: _identificacion,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.username],
                        decoration: InputDecoration(
                          labelText: l.campoCedula,
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        validator: (valor) =>
                            RegExp(r'^[0-9]{10,13}$')
                                .hasMatch(valor?.trim() ?? '')
                            ? null
                            : l.errorCedula,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('campo-contrasena'),
                        controller: _contrasena,
                        obscureText: _ocultar,
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[AutofillHints.password],
                        onFieldSubmitted: (_) => _ingresar(),
                        decoration: InputDecoration(
                          labelText: l.campoContrasena,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _ocultar
                                ? l.mostrarContrasena
                                : l.ocultarContrasena,
                            onPressed: () =>
                                setState(() => _ocultar = !_ocultar),
                            icon: Icon(
                              _ocultar
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (valor) => (valor ?? '').length >= 8
                            ? null
                            : l.errorContrasena,
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: textos.bodyMedium?.copyWith(
                            color: esquema.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _enviando ? null : _ingresar,
                        child: _enviando
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l.botonIngresar),
                      ),
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => const DialogoRecuperacion(),
                        ),
                        child: Text(l.olvidasteContrasena),
                      ),
                      Text(
                        l.intentosFallidos(_intentosFallidos),
                        textAlign: TextAlign.center,
                        style: textos.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: esquema.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    Icon(
                      esConductor ? Icons.nfc : Icons.badge_outlined,
                      color: esquema.onSecondaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        esConductor ? l.ayudaConductor : l.ayudaControlador,
                        style: textos.bodyMedium?.copyWith(
                          color: esquema.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (esConductor) ...<Widget>[
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(l.sinCuenta),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PantallaRegistro(),
                      ),
                    ),
                    child: Text(l.registrate),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(
              l.pieDireccion,
              textAlign: TextAlign.center,
              style: textos.bodySmall?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
