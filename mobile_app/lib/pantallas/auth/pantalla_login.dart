import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/api/error_api.dart';
import '../../estado/proveedores.dart';
import '../../l10n/app_localizations.dart';
import '../../recursos/imagenes.dart';
import '../../tema/tema_app.dart';
import '../../widgets/selector_idioma.dart';
import '../../widgets/selector_tema.dart';
import '../../widgets/simert_ui.dart';
import '../pantalla_muestra_tipografica.dart';
import 'dialogo_recuperacion.dart';
import 'pantalla_registro.dart';

/// Pantalla 1 del PDF — Login Conductor / Controlador (`POST /auth/login`).
///
/// El contrato identifica por cédula o RUC (`^[0-9]{10,13}$`), así que el
/// campo es "Cédula". La pestaña solo cambia los textos de ayuda: la app
/// enruta según el `rol` que devuelve el servidor. Los textos salen del ARB
/// (GPE S7) y el logotipo de `Imagenes`.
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

  /// Tarifa oficial de la Zona A en dólares (se formatea por idioma).
  static const double _tarifaZonaA = 0.50;
  bool _ocultar = true;
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (ref.read(modoDemoProvider)) {
      _llenarDemo();
    }
  }

  @override
  void dispose() {
    _identificacion.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  void _llenarDemo() {
    _identificacion.text = _perfil == _PerfilIngreso.conductor
        ? CredencialesDemo.conductor
        : CredencialesDemo.controlador;
    _contrasena.text = CredencialesDemo.contrasena;
  }

  void _cambiarPerfil(_PerfilIngreso perfil) {
    setState(() {
      _perfil = perfil;
      _error = null;
      if (ref.read(modoDemoProvider)) {
        _llenarDemo();
      }
    });
  }

  Future<void> _ingresar() async {
    if (_formulario.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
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
    final SimertMarca marca = context.marca;
    final TextTheme textos = tema.textTheme;
    final bool esConductor = _perfil == _PerfilIngreso.conductor;
    final bool demo = ref.watch(modoDemoProvider);
    final AppLocalizations l = AppLocalizations.of(context);
    final double arriba = MediaQuery.paddingOf(context).top;
    const double solape = 64;

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            // Bloque rojo con la marca.
            Container(
              decoration: BoxDecoration(
                color: marca.cabecera,
                border: Border(
                  bottom: BorderSide(color: marca.franja, width: 6),
                ),
              ),
              padding: EdgeInsets.fromLTRB(24, arriba + 20, 12, solape + 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Image.asset(
                        Imagenes.logoOscuro,
                        height: 32,
                        semanticLabel: l.loginLogoSemantica,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.loginMunicipio.toUpperCase(),
                          style: textos.labelLarge?.copyWith(
                            color: marca.sobreCabecera,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      IconTheme(
                        data: IconThemeData(color: marca.sobreCabecera),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            IconButton(
                              tooltip: l.loginMuestraTipografica,
                              icon: const Icon(Icons.text_fields),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const PantallaMuestraTipografica(),
                                ),
                              ),
                            ),
                            const SelectorIdioma(),
                            const SelectorTema(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    l.loginMarca.replaceFirst(' ', '\n'),
                    style: textos.displaySmall?.copyWith(
                      color: marca.sobreCabecera,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.loginLema,
                    style: textos.titleMedium?.copyWith(
                      color: marca.sobreCabecera,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -solape),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _tarjetaFormulario(tema, marca, l),
                        const SizedBox(height: 16),
                        AvisoSimert(
                          icono: esConductor
                              ? Icons.contactless_outlined
                              : Icons.badge_outlined,
                          child: Text(
                            esConductor
                                ? l.loginAyudaConductor
                                : l.loginAyudaControlador,
                          ),
                        ),
                        if (demo) ...<Widget>[
                          const SizedBox(height: 12),
                          _AvisoDemo(alSalir: _salirDemo),
                        ],
                        const SizedBox(height: 20),
                        if (esConductor)
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                l.loginSinCuenta,
                                style: textos.bodyMedium?.copyWith(
                                  color: marca.textoSuave,
                                ),
                              ),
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
                        Text(
                          l.loginTarifaZonaA(_tarifaZonaA),
                          textAlign: TextAlign.center,
                          style: textos.bodySmall?.copyWith(
                            color: marca.textoSuave,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.loginPie,
                          textAlign: TextAlign.center,
                          style: textos.bodySmall?.copyWith(
                            color: marca.textoSuave,
                          ),
                        ),
                        if (!demo)
                          Center(
                            child: TextButton.icon(
                              onPressed: () => notificadorModoDemo.value = true,
                              icon: const Icon(Icons.science_outlined, size: 18),
                              label: Text(l.demoProbar),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _salirDemo() => notificadorModoDemo.value = false;

  Widget _tarjetaFormulario(
    ThemeData tema,
    SimertMarca marca,
    AppLocalizations l,
  ) {
    return Material(
      color: marca.tarjeta,
      elevation: 6,
      shadowColor: marca.negro.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              InterruptorSegmentos<_PerfilIngreso>(
                opciones: <({_PerfilIngreso valor, String etiqueta})>[
                  (valor: _PerfilIngreso.conductor, etiqueta: l.loginConductor),
                  (
                    valor: _PerfilIngreso.controlador,
                    etiqueta: l.loginControlador,
                  ),
                ],
                seleccion: _perfil,
                alCambiar: _cambiarPerfil,
              ),
              const SizedBox(height: 20),
              EtiquetaCampo(l.loginCedula),
              TextFormField(
                key: const Key('campo-identificacion'),
                controller: _identificacion,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.username],
                decoration: const InputDecoration(hintText: '1104567890'),
                validator: (valor) =>
                    RegExp(r'^[0-9]{10,13}$').hasMatch(valor?.trim() ?? '')
                    ? null
                    : l.loginCedulaInvalida,
              ),
              const SizedBox(height: 14),
              EtiquetaCampo(l.loginContrasena),
              TextFormField(
                key: const Key('campo-contrasena'),
                controller: _contrasena,
                obscureText: _ocultar,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                onFieldSubmitted: (_) => _ingresar(),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: '••••••••',
                  helperText: l.loginFaltanCaracteres(
                    _contrasena.text.length >= 8
                        ? 0
                        : 8 - _contrasena.text.length,
                  ),
                  suffixIcon: IconButton(
                    tooltip: _ocultar ? l.loginMostrar : l.loginOcultar,
                    onPressed: () => setState(() => _ocultar = !_ocultar),
                    icon: Icon(
                      _ocultar
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (valor) => (valor ?? '').length >= 8
                    ? null
                    : l.loginContrasenaCorta,
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: tema.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _enviando ? null : _ingresar,
                child: _enviando
                    ? const CargandoBoton()
                    : Text(l.loginIngresar),
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const DialogoRecuperacion(),
                  ),
                  child: Text(l.loginOlvidaste),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explica el modo demostración y las cuentas sembradas.
class _AvisoDemo extends StatelessWidget {
  const _AvisoDemo({required this.alSalir});

  final VoidCallback alSalir;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final AppLocalizations l = AppLocalizations.of(context);
    return TarjetaSimert(
      colorBorde: marca.bordeAviso,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.science_outlined, color: marca.sobreAviso),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.demoTitulo,
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l.demoDescripcion(
              CredencialesDemo.contrasena,
              CredencialesDemo.conductor,
              CredencialesDemo.controlador,
            ),
            style: tema.textTheme.bodySmall?.copyWith(color: marca.textoSuave),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: alSalir,
              child: Text(l.demoSalir),
            ),
          ),
        ],
      ),
    );
  }
}
