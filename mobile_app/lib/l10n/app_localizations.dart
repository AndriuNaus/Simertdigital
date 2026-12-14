import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Título de la app en el sistema.
  ///
  /// In es, this message translates to:
  /// **'SIMERT Digital · Loja'**
  String get appTitulo;

  /// Título de la barra superior del login.
  ///
  /// In es, this message translates to:
  /// **'Municipio de Loja'**
  String get loginMunicipio;

  /// semanticLabel del logotipo para lectores de pantalla.
  ///
  /// In es, this message translates to:
  /// **'Logotipo de SIMERT Digital'**
  String get logoSemantica;

  /// Lema bajo el logotipo.
  ///
  /// In es, this message translates to:
  /// **'Estaciona con tu sticker NFC. Sin tarjetas de cartón.'**
  String get loginLema;

  /// Fecha actual con formato largo según el idioma.
  ///
  /// In es, this message translates to:
  /// **'Hoy, {fecha}'**
  String loginFechaHoy(DateTime fecha);

  /// Tarifa por hora con formato de moneda en dólares.
  ///
  /// In es, this message translates to:
  /// **'Tarifa de referencia: {monto} por hora'**
  String loginTarifa(double monto);

  /// Segmento para ingresar como conductor.
  ///
  /// In es, this message translates to:
  /// **'Conductor'**
  String get perfilConductor;

  /// Segmento para ingresar como controlador municipal.
  ///
  /// In es, this message translates to:
  /// **'Controlador'**
  String get perfilControlador;

  /// Etiqueta del campo de identificación.
  ///
  /// In es, this message translates to:
  /// **'Cédula'**
  String get campoCedula;

  /// Error de validación de la cédula.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu cédula (10 a 13 dígitos).'**
  String get errorCedula;

  /// Etiqueta del campo de contraseña.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get campoContrasena;

  /// Error de validación de la contraseña.
  ///
  /// In es, this message translates to:
  /// **'La contraseña tiene al menos 8 caracteres.'**
  String get errorContrasena;

  /// Tooltip del botón que muestra la contraseña.
  ///
  /// In es, this message translates to:
  /// **'Mostrar contraseña'**
  String get mostrarContrasena;

  /// Tooltip del botón que oculta la contraseña.
  ///
  /// In es, this message translates to:
  /// **'Ocultar contraseña'**
  String get ocultarContrasena;

  /// Botón para iniciar sesión.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get botonIngresar;

  /// Enlace a la recuperación de contraseña.
  ///
  /// In es, this message translates to:
  /// **'¿Olvidaste tu contraseña?'**
  String get olvidasteContrasena;

  /// Ayuda para el perfil conductor.
  ///
  /// In es, this message translates to:
  /// **'Activa la ubicación de tu teléfono para registrar tu parqueo. El NFC solo se usa una vez, al vincular tu sticker.'**
  String get ayudaConductor;

  /// Ayuda para el perfil controlador.
  ///
  /// In es, this message translates to:
  /// **'Las cuentas de controlador las crea la Dirección de Tránsito. Activa el NFC para leer los stickers.'**
  String get ayudaControlador;

  /// Pregunta antes del enlace de registro.
  ///
  /// In es, this message translates to:
  /// **'¿Aún no tienes cuenta?'**
  String get sinCuenta;

  /// Enlace a la pantalla de registro.
  ///
  /// In es, this message translates to:
  /// **'Regístrate'**
  String get registrate;

  /// Pie de la pantalla de login.
  ///
  /// In es, this message translates to:
  /// **'Dirección de Tránsito · Municipio de Loja'**
  String get pieDireccion;

  /// Tooltip del botón que abre la muestra tipográfica.
  ///
  /// In es, this message translates to:
  /// **'Muestra tipográfica'**
  String get muestraTooltip;

  /// Título de la pantalla de pesos de la fuente.
  ///
  /// In es, this message translates to:
  /// **'Muestra tipográfica'**
  String get muestraTitulo;

  /// Frase para ver cada peso de la fuente.
  ///
  /// In es, this message translates to:
  /// **'Parqueo tarifado en el centro de Loja'**
  String get muestraFrase;

  /// Etiqueta del peso tipográfico.
  ///
  /// In es, this message translates to:
  /// **'Peso {peso}'**
  String muestraPeso(int peso);

  /// Contador de intentos de ingreso fallidos; prueba el plural con 0, 1 y varios.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =0{Sin intentos fallidos} =1{1 intento fallido} other{{cantidad} intentos fallidos}}'**
  String intentosFallidos(int cantidad);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
