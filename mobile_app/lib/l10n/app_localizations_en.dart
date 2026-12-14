// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitulo => 'SIMERT Digital · Loja';

  @override
  String get loginMunicipio => 'Municipality of Loja';

  @override
  String get logoSemantica => 'SIMERT Digital logo';

  @override
  String get loginLema => 'Park with your NFC sticker. No paper cards.';

  @override
  String loginFechaHoy(DateTime fecha) {
    final intl.DateFormat fechaDateFormat = intl.DateFormat.yMMMMEEEEd(
      localeName,
    );
    final String fechaString = fechaDateFormat.format(fecha);

    return 'Today, $fechaString';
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

    return 'Reference rate: $montoString per hour';
  }

  @override
  String get perfilConductor => 'Driver';

  @override
  String get perfilControlador => 'Parking officer';

  @override
  String get campoCedula => 'ID number';

  @override
  String get errorCedula => 'Enter your ID number (10 to 13 digits).';

  @override
  String get campoContrasena => 'Password';

  @override
  String get errorContrasena => 'The password has at least 8 characters.';

  @override
  String get mostrarContrasena => 'Show password';

  @override
  String get ocultarContrasena => 'Hide password';

  @override
  String get botonIngresar => 'Sign in';

  @override
  String get olvidasteContrasena => 'Forgot your password?';

  @override
  String get ayudaConductor =>
      'Turn on your phone\'s location to register your parking. NFC is used only once, when you link your sticker.';

  @override
  String get ayudaControlador =>
      'Officer accounts are created by the Traffic Department. Turn on NFC to read the stickers.';

  @override
  String get sinCuenta => 'Don\'t have an account yet?';

  @override
  String get registrate => 'Sign up';

  @override
  String get pieDireccion => 'Traffic Department · Municipality of Loja';

  @override
  String get muestraTooltip => 'Type specimen';

  @override
  String get muestraTitulo => 'Type specimen';

  @override
  String get muestraFrase => 'Metered parking in downtown Loja';

  @override
  String muestraPeso(int peso) {
    return 'Weight $peso';
  }

  @override
  String intentosFallidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad failed attempts',
      one: '1 failed attempt',
      zero: 'No failed attempts',
    );
    return '$_temp0';
  }
}
