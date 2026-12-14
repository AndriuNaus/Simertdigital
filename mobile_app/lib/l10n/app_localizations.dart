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
    Locale('es'),
    Locale('en'),
  ];

  /// Título de la app en el selector de tareas (main.dart).
  ///
  /// In es, this message translates to:
  /// **'SIMERT Digital · Loja'**
  String get appTitulo;

  /// Botón principal del inicio del conductor y título de la pantalla a la que lleva.
  ///
  /// In es, this message translates to:
  /// **'Iniciar parqueo'**
  String get iniciarParqueo;

  /// No description provided for @inicioMarca.
  ///
  /// In es, this message translates to:
  /// **'SIMERT DIGITAL · LOJA'**
  String get inicioMarca;

  /// No description provided for @inicioSaludo.
  ///
  /// In es, this message translates to:
  /// **'Hola, {nombre}'**
  String inicioSaludo(String nombre);

  /// No description provided for @inicioNecesitaSticker.
  ///
  /// In es, this message translates to:
  /// **'Para parquear, {placa} necesita un sticker NFC activo.'**
  String inicioNecesitaSticker(String placa);

  /// No description provided for @inicioSaldoDisponible.
  ///
  /// In es, this message translates to:
  /// **'Saldo disponible'**
  String get inicioSaldoDisponible;

  /// No description provided for @inicioRecargar.
  ///
  /// In es, this message translates to:
  /// **'Recargar'**
  String get inicioRecargar;

  /// No description provided for @inicioVehiculoConSticker.
  ///
  /// In es, this message translates to:
  /// **'{descripcion} · Sticker activo'**
  String inicioVehiculoConSticker(String descripcion);

  /// No description provided for @inicioVehiculoSinSticker.
  ///
  /// In es, this message translates to:
  /// **'{descripcion} · Sin sticker activo'**
  String inicioVehiculoSinSticker(String descripcion);

  /// No description provided for @inicioCambiar.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get inicioCambiar;

  /// No description provided for @inicioRegistraVehiculo.
  ///
  /// In es, this message translates to:
  /// **'Registra tu vehículo'**
  String get inicioRegistraVehiculo;

  /// No description provided for @inicioRegistraVehiculoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Ingresa la placa y escanea una sola vez el sticker NFC del parabrisas. Después parqueas solo con tu ubicación.'**
  String get inicioRegistraVehiculoAyuda;

  /// No description provided for @inicioRegistrarMiVehiculo.
  ///
  /// In es, this message translates to:
  /// **'Registrar mi vehículo'**
  String get inicioRegistrarMiVehiculo;

  /// No description provided for @inicioParqueoActivo.
  ///
  /// In es, this message translates to:
  /// **'Parqueo activo · {placa}'**
  String inicioParqueoActivo(String placa);

  /// No description provided for @inicioParqueoActivoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Zona {zona} · {tramo}\nVence a las {hora}'**
  String inicioParqueoActivoDetalle(String zona, String tramo, String hora);

  /// No description provided for @inicioZonasTarifadas.
  ///
  /// In es, this message translates to:
  /// **'Zonas tarifadas'**
  String get inicioZonasTarifadas;

  /// No description provided for @inicioTarifaZona.
  ///
  /// In es, this message translates to:
  /// **'Zona {zona} · {tarifa}/{bloque} min · máx. {maximo}'**
  String inicioTarifaZona(
    String zona,
    String tarifa,
    int bloque,
    String maximo,
  );

  /// No description provided for @inicioMargenGps.
  ///
  /// In es, this message translates to:
  /// **'Al iniciar se valida tu ubicación GPS (margen de 15 m).'**
  String get inicioMargenGps;

  /// No description provided for @saldoMontoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Elige un monto entre \$1.00 y \$500.00.'**
  String get saldoMontoInvalido;

  /// No description provided for @saldoRecargaAcreditada.
  ///
  /// In es, this message translates to:
  /// **'Recarga {codigo} acreditada: {monto}.'**
  String saldoRecargaAcreditada(String codigo, String monto);

  /// No description provided for @saldoVirtualDisponible.
  ///
  /// In es, this message translates to:
  /// **'Saldo virtual disponible'**
  String get saldoVirtualDisponible;

  /// No description provided for @saldoRecargarSaldo.
  ///
  /// In es, this message translates to:
  /// **'Recargar saldo'**
  String get saldoRecargarSaldo;

  /// No description provided for @saldoOtroMonto.
  ///
  /// In es, this message translates to:
  /// **'Otro monto (USD)'**
  String get saldoOtroMonto;

  /// No description provided for @saldoRangoMonto.
  ///
  /// In es, this message translates to:
  /// **'Entre \$1.00 y \$500.00'**
  String get saldoRangoMonto;

  /// No description provided for @saldoGenerarOrden.
  ///
  /// In es, this message translates to:
  /// **'Generar orden de recarga'**
  String get saldoGenerarOrden;

  /// No description provided for @saldoGenerarOrdenDe.
  ///
  /// In es, this message translates to:
  /// **'Generar orden de {monto}'**
  String saldoGenerarOrdenDe(String monto);

  /// No description provided for @saldoInstruccionesTransferencia.
  ///
  /// In es, this message translates to:
  /// **'Transfiere el monto a la cuenta de recaudación del proyecto con el código de la orden en el concepto. Se acredita al conciliar el correo del banco (Banco de Loja, Pichincha o Guayaquil).'**
  String get saldoInstruccionesTransferencia;

  /// No description provided for @saldoHistorial.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get saldoHistorial;

  /// No description provided for @saldoVerTodo.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get saldoVerTodo;

  /// No description provided for @saldoSinMovimientos.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes movimientos.'**
  String get saldoSinMovimientos;

  /// No description provided for @saldoOrdenPendiente.
  ///
  /// In es, this message translates to:
  /// **'Pendiente de pago'**
  String get saldoOrdenPendiente;

  /// No description provided for @saldoOrdenAcreditada.
  ///
  /// In es, this message translates to:
  /// **'Acreditada'**
  String get saldoOrdenAcreditada;

  /// No description provided for @saldoOrdenExpirada.
  ///
  /// In es, this message translates to:
  /// **'Expirada'**
  String get saldoOrdenExpirada;

  /// No description provided for @saldoOrdenAnulada.
  ///
  /// In es, this message translates to:
  /// **'Anulada'**
  String get saldoOrdenAnulada;

  /// No description provided for @saldoOrdenTitulo.
  ///
  /// In es, this message translates to:
  /// **'Orden de recarga · {estado}'**
  String saldoOrdenTitulo(String estado);

  /// No description provided for @saldoCodigoConcepto.
  ///
  /// In es, this message translates to:
  /// **'Código para el concepto'**
  String get saldoCodigoConcepto;

  /// No description provided for @saldoCopiarCodigo.
  ///
  /// In es, this message translates to:
  /// **'Copiar código'**
  String get saldoCopiarCodigo;

  /// No description provided for @saldoCodigoCopiado.
  ///
  /// In es, this message translates to:
  /// **'Código copiado.'**
  String get saldoCodigoCopiado;

  /// No description provided for @saldoOrdenMontoVence.
  ///
  /// In es, this message translates to:
  /// **'Monto: {monto} · vence {fecha}'**
  String saldoOrdenMontoVence(String monto, String fecha);

  /// No description provided for @saldoActualizarEstado.
  ///
  /// In es, this message translates to:
  /// **'Actualizar estado'**
  String get saldoActualizarEstado;

  /// No description provided for @saldoHistorialMovimientos.
  ///
  /// In es, this message translates to:
  /// **'Historial de movimientos'**
  String get saldoHistorialMovimientos;

  /// No description provided for @saldoCargarMas.
  ///
  /// In es, this message translates to:
  /// **'Cargar más'**
  String get saldoCargarMas;

  /// No description provided for @verificacionTitulo.
  ///
  /// In es, this message translates to:
  /// **'Resultado de verificación'**
  String get verificacionTitulo;

  /// No description provided for @verificacionSiguiente.
  ///
  /// In es, this message translates to:
  /// **'Verificar siguiente vehículo'**
  String get verificacionSiguiente;

  /// No description provided for @verificacionQuedan.
  ///
  /// In es, this message translates to:
  /// **'{minutos, plural, =1{Queda 1 min} other{Quedan {minutos} min}} · vence {hora}'**
  String verificacionQuedan(int minutos, String hora);

  /// No description provided for @verificacionEnGracia.
  ///
  /// In es, this message translates to:
  /// **'Venció a las {hora} · dentro de los 15 min de gracia'**
  String verificacionEnGracia(String hora);

  /// No description provided for @verificacionVencido.
  ///
  /// In es, this message translates to:
  /// **'Venció hace {duracion} · a las {hora}'**
  String verificacionVencido(String duracion, String hora);

  /// No description provided for @verificacionMetodoNfc.
  ///
  /// In es, this message translates to:
  /// **'Sticker leído por NFC'**
  String get verificacionMetodoNfc;

  /// No description provided for @verificacionMetodoCodigo.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda por código impreso'**
  String get verificacionMetodoCodigo;

  /// No description provided for @verificacionMetodoPlaca.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda por placa'**
  String get verificacionMetodoPlaca;

  /// No description provided for @verificacionVehiculo.
  ///
  /// In es, this message translates to:
  /// **'Vehículo'**
  String get verificacionVehiculo;

  /// No description provided for @verificacionZona.
  ///
  /// In es, this message translates to:
  /// **'Zona'**
  String get verificacionZona;

  /// No description provided for @verificacionInicio.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get verificacionInicio;

  /// No description provided for @verificacionTiempoReservado.
  ///
  /// In es, this message translates to:
  /// **'Tiempo reservado'**
  String get verificacionTiempoReservado;

  /// No description provided for @verificacionSinCamara.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la cámara.'**
  String get verificacionSinCamara;

  /// No description provided for @verificacionNovedadRegistradaMensaje.
  ///
  /// In es, this message translates to:
  /// **'Novedad registrada: {monto}.'**
  String verificacionNovedadRegistradaMensaje(String monto);

  /// No description provided for @verificacionCepo.
  ///
  /// In es, this message translates to:
  /// **'cepo'**
  String get verificacionCepo;

  /// No description provided for @verificacionGrua.
  ///
  /// In es, this message translates to:
  /// **'grúa'**
  String get verificacionGrua;

  /// No description provided for @verificacionSancionSugerida.
  ///
  /// In es, this message translates to:
  /// **'Sanción sugerida: {monto}{medidas} · {minutos, plural, =1{1 min excedido} other{{minutos} min excedidos}}'**
  String verificacionSancionSugerida(String monto, String medidas, int minutos);

  /// No description provided for @verificacionObservacion.
  ///
  /// In es, this message translates to:
  /// **'Observación (opcional)'**
  String get verificacionObservacion;

  /// No description provided for @verificacionNovedadRegistrada.
  ///
  /// In es, this message translates to:
  /// **'Novedad registrada · {monto}'**
  String verificacionNovedadRegistrada(String monto);

  /// No description provided for @verificacionConFoto.
  ///
  /// In es, this message translates to:
  /// **'Con foto de evidencia'**
  String get verificacionConFoto;

  /// No description provided for @verificacionFaltaFoto.
  ///
  /// In es, this message translates to:
  /// **'Falta subir la foto'**
  String get verificacionFaltaFoto;

  /// No description provided for @verificacionSinFoto.
  ///
  /// In es, this message translates to:
  /// **'Sin foto de evidencia'**
  String get verificacionSinFoto;

  /// No description provided for @verificacionAdjuntarFoto.
  ///
  /// In es, this message translates to:
  /// **'Adjuntar foto de evidencia'**
  String get verificacionAdjuntarFoto;

  /// No description provided for @verificacionFotoLista.
  ///
  /// In es, this message translates to:
  /// **'Foto lista · {archivo}'**
  String verificacionFotoLista(String archivo);

  /// No description provided for @verificacionSubirFoto.
  ///
  /// In es, this message translates to:
  /// **'Subir foto'**
  String get verificacionSubirFoto;

  /// No description provided for @verificacionRegistrarNovedad.
  ///
  /// In es, this message translates to:
  /// **'Registrar novedad'**
  String get verificacionRegistrarNovedad;

  /// No description provided for @verificacionOmitir.
  ///
  /// In es, this message translates to:
  /// **'Omitir y verificar siguiente'**
  String get verificacionOmitir;

  /// No description provided for @loginMunicipio.
  ///
  /// In es, this message translates to:
  /// **'Municipio de Loja'**
  String get loginMunicipio;

  /// No description provided for @loginMarca.
  ///
  /// In es, this message translates to:
  /// **'SIMERT Digital'**
  String get loginMarca;

  /// No description provided for @loginLema.
  ///
  /// In es, this message translates to:
  /// **'Estaciona con tu sticker NFC. Sin tarjetas de cartón.'**
  String get loginLema;

  /// No description provided for @loginConductor.
  ///
  /// In es, this message translates to:
  /// **'Conductor'**
  String get loginConductor;

  /// No description provided for @loginControlador.
  ///
  /// In es, this message translates to:
  /// **'Controlador'**
  String get loginControlador;

  /// No description provided for @loginCedula.
  ///
  /// In es, this message translates to:
  /// **'Cédula'**
  String get loginCedula;

  /// No description provided for @loginCedulaInvalida.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu cédula (10 a 13 dígitos).'**
  String get loginCedulaInvalida;

  /// No description provided for @loginContrasena.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get loginContrasena;

  /// No description provided for @loginMostrar.
  ///
  /// In es, this message translates to:
  /// **'Mostrar'**
  String get loginMostrar;

  /// No description provided for @loginOcultar.
  ///
  /// In es, this message translates to:
  /// **'Ocultar'**
  String get loginOcultar;

  /// No description provided for @loginContrasenaCorta.
  ///
  /// In es, this message translates to:
  /// **'La contraseña tiene al menos 8 caracteres.'**
  String get loginContrasenaCorta;

  /// No description provided for @loginIngresar.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get loginIngresar;

  /// No description provided for @loginOlvidaste.
  ///
  /// In es, this message translates to:
  /// **'¿Olvidaste tu contraseña?'**
  String get loginOlvidaste;

  /// No description provided for @loginAyudaConductor.
  ///
  /// In es, this message translates to:
  /// **'Activa la ubicación de tu teléfono para registrar tu parqueo. El NFC solo se usa una vez, al vincular tu sticker.'**
  String get loginAyudaConductor;

  /// No description provided for @loginAyudaControlador.
  ///
  /// In es, this message translates to:
  /// **'Las cuentas de controlador las crea la Dirección de Tránsito. Activa el NFC para leer los stickers.'**
  String get loginAyudaControlador;

  /// No description provided for @loginSinCuenta.
  ///
  /// In es, this message translates to:
  /// **'¿Aún no tienes cuenta?'**
  String get loginSinCuenta;

  /// No description provided for @loginRegistrate.
  ///
  /// In es, this message translates to:
  /// **'Regístrate'**
  String get loginRegistrate;

  /// No description provided for @loginPie.
  ///
  /// In es, this message translates to:
  /// **'Dirección de Tránsito · Municipio de Loja'**
  String get loginPie;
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
