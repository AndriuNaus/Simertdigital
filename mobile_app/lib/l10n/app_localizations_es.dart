// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitulo => 'SIMERT Digital · Loja';

  @override
  String get loginMunicipio => 'Municipio de Loja';

  @override
  String get logoSemantica => 'Logotipo de SIMERT Digital';

  @override
  String get loginLema =>
      'Estaciona con tu sticker NFC. Sin tarjetas de cartón.';

  @override
  String loginFechaHoy(DateTime fecha) {
    final intl.DateFormat fechaDateFormat = intl.DateFormat.yMMMMEEEEd(
      localeName,
    );
    final String fechaString = fechaDateFormat.format(fecha);

    return 'Hoy, $fechaString';
  }

  @override
  String loginTarifa(double monto) {
    final intl.NumberFormat montoNumberFormat = intl.NumberFormat.currency(
      locale: localeName,
      name: 'USD',
      symbol: '\$',
      decimalDigits: 2,
    );
    final String montoString = montoNumberFormat.format(monto);

    return 'Tarifa de referencia: $montoString por hora';
  }

  @override
  String get perfilConductor => 'Conductor';

  @override
  String get perfilControlador => 'Controlador';

  @override
  String get campoCedula => 'Cédula';

  @override
  String get errorCedula => 'Ingresa tu cédula (10 a 13 dígitos).';

  @override
  String get campoContrasena => 'Contraseña';

  @override
  String get errorContrasena => 'La contraseña tiene al menos 8 caracteres.';

  @override
  String get mostrarContrasena => 'Mostrar contraseña';

  @override
  String get ocultarContrasena => 'Ocultar contraseña';

  @override
  String get botonIngresar => 'Ingresar';

  @override
  String get olvidasteContrasena => '¿Olvidaste tu contraseña?';

  @override
  String get ayudaConductor =>
      'Activa la ubicación de tu teléfono para registrar tu parqueo. El NFC solo se usa una vez, al vincular tu sticker.';

  @override
  String get ayudaControlador =>
      'Las cuentas de controlador las crea la Dirección de Tránsito. Activa el NFC para leer los stickers.';

  @override
  String get sinCuenta => '¿Aún no tienes cuenta?';

  @override
  String get registrate => 'Regístrate';

  @override
  String get pieDireccion => 'Dirección de Tránsito · Municipio de Loja';

  @override
  String get muestraTooltip => 'Muestra tipográfica';

  @override
  String get muestraTitulo => 'Muestra tipográfica';

  @override
  String get muestraFrase => 'Parqueo tarifado en el centro de Loja';

  @override
  String muestraPeso(int peso) {
    return 'Peso $peso';
  }

  @override
  String intentosFallidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad intentos fallidos',
      one: '1 intento fallido',
      zero: 'Sin intentos fallidos',
    );
    return '$_temp0';
  }
}
