import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../recursos/imagenes.dart';
import '../../widgets/selector_idioma.dart';
import '../../widgets/selector_tema.dart';
import '../../widgets/vista_asincrona.dart';
import '../pantalla_muestra_tipografica.dart';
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

  /// Mínimo del contrato (`POST /auth/login`): 8 caracteres.
  static const int _minimoContrasena = 8;

  /// Tarifa oficial de la Zona A (Ordenanza 050-2022), en dólares por hora.
  static const double _tarifaZonaA = 0.50;

  @override
  void initState() {
    super.initState();
    // Redibuja la ayuda con plural mientras se escribe la contraseña.
    _contrasena.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _identificacion.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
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
          .iniciarSesion(
            identificacion: _identificacion.text.trim(),
            contrasena: _contrasena.text,
          );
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
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final bool esConductor = _perfil == _PerfilIngreso.conductor;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.loginMunicipio),
        actions: <Widget>[
          IconButton(
            tooltip: l.loginMuestraTipografica,
            icon: const Icon(Icons.text_fields),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PantallaMuestraTipografica(),
              ),
            ),
          ),
          const SelectorIdioma(),
          const SelectorTema(),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: CuerpoPantalla(
          anchoMaximo: 480,
          children: <Widget>[
            Row(
              children: <Widget>[
                // Logotipo por modo: se elige con el brillo del tema activo,
                // no con el del sistema, para respetar el selector de tema.
                Image.asset(
                  tema.brightness == Brightness.dark
                      ? Imagenes.logoOscuro
                      : Imagenes.logo,
                  width: 72,
                  height: 72,
                  semanticLabel: l.loginLogoSemantica,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    l.loginMarca,
                    style: textos.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: esquema.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l.loginLema,
              style: textos.bodyLarge?.copyWith(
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
                            label: Text(l.loginConductor),
                            icon: const Icon(Icons.directions_car_outlined),
                          ),
                          ButtonSegment<_PerfilIngreso>(
                            value: _PerfilIngreso.controlador,
                            label: Text(l.loginControlador),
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
                          labelText: l.loginCedula,
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        validator: (valor) =>
                            RegExp(
                              r'^[0-9]{10,13}$',
                            ).hasMatch(valor?.trim() ?? '')
                            ? null
                            : l.loginCedulaInvalida,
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
                          labelText: l.loginContrasena,
                          helperText: l.loginFaltanCaracteres(
                            (_minimoContrasena - _contrasena.text.length).clamp(
                              0,
                              _minimoContrasena,
                            ),
                          ),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _ocultar ? l.loginMostrar : l.loginOcultar,
                            onPressed: () =>
                                setState(() => _ocultar = !_ocultar),
                            icon: Icon(
                              _ocultar
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (valor) =>
                            (valor ?? '').length >= _minimoContrasena
                            ? null
                            : l.loginContrasenaCorta,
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
                            : Text(l.loginIngresar),
                      ),
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => const DialogoRecuperacion(),
                        ),
                        child: Text(l.loginOlvidaste),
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
                        esConductor
                            ? l.loginAyudaConductor
                            : l.loginAyudaControlador,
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
                  Text(l.loginSinCuenta),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PantallaRegistro(),
                      ),
                    ),
                    child: Text(l.loginRegistrate),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(
              l.loginTarifaZonaA(_tarifaZonaA),
              textAlign: TextAlign.center,
              style: textos.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              l.loginPie,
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
