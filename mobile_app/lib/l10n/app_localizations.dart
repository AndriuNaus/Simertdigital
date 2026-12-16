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

  /// Título de la barra superior del login: institución dueña del sistema.
  ///
  /// In es, this message translates to:
  /// **'Municipio de Loja'**
  String get loginMunicipio;

  /// Nombre de la app junto al logotipo. Es marca: no se traduce.
  ///
  /// In es, this message translates to:
  /// **'SIMERT Digital'**
  String get loginMarca;

  /// Lema bajo el nombre de la app en el login.
  ///
  /// In es, this message translates to:
  /// **'Estaciona con tu sticker NFC. Sin tarjetas de cartón.'**
  String get loginLema;

  /// Pestaña del selector de perfil para el conductor.
  ///
  /// In es, this message translates to:
  /// **'Conductor'**
  String get loginConductor;

  /// Pestaña del selector de perfil para el controlador municipal.
  ///
  /// In es, this message translates to:
  /// **'Controlador'**
  String get loginControlador;

  /// Etiqueta del campo de identificación (cédula o RUC).
  ///
  /// In es, this message translates to:
  /// **'Cédula'**
  String get loginCedula;

  /// Error de validación cuando la cédula no tiene 10 a 13 dígitos.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu cédula (10 a 13 dígitos).'**
  String get loginCedulaInvalida;

  /// Etiqueta del campo de contraseña.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get loginContrasena;

  /// Tooltip del botón del ojo cuando la contraseña está oculta.
  ///
  /// In es, this message translates to:
  /// **'Mostrar'**
  String get loginMostrar;

  /// Tooltip del botón del ojo cuando la contraseña se ve.
  ///
  /// In es, this message translates to:
  /// **'Ocultar'**
  String get loginOcultar;

  /// Error de validación cuando la contraseña tiene menos de 8 caracteres.
  ///
  /// In es, this message translates to:
  /// **'La contraseña tiene al menos 8 caracteres.'**
  String get loginContrasenaCorta;

  /// Botón principal para iniciar sesión.
  ///
  /// In es, this message translates to:
  /// **'Ingresar'**
  String get loginIngresar;

  /// Enlace que abre el diálogo de recuperación de contraseña.
  ///
  /// In es, this message translates to:
  /// **'¿Olvidaste tu contraseña?'**
  String get loginOlvidaste;

  /// Tarjeta de ayuda cuando está elegido el perfil conductor.
  ///
  /// In es, this message translates to:
  /// **'Activa la ubicación de tu teléfono para registrar tu parqueo. El NFC solo se usa una vez, al vincular tu sticker.'**
  String get loginAyudaConductor;

  /// Tarjeta de ayuda cuando está elegido el perfil controlador.
  ///
  /// In es, this message translates to:
  /// **'Las cuentas de controlador las crea la Dirección de Tránsito. Activa el NFC para leer los stickers.'**
  String get loginAyudaControlador;

  /// Texto antes del enlace de registro.
  ///
  /// In es, this message translates to:
  /// **'¿Aún no tienes cuenta?'**
  String get loginSinCuenta;

  /// Enlace a la pantalla de registro de conductor.
  ///
  /// In es, this message translates to:
  /// **'Regístrate'**
  String get loginRegistrate;

  /// Pie de página del login con la dependencia municipal.
  ///
  /// In es, this message translates to:
  /// **'Dirección de Tránsito · Municipio de Loja'**
  String get loginPie;

  /// semanticLabel del logotipo para lectores de pantalla (TalkBack).
  ///
  /// In es, this message translates to:
  /// **'Logotipo de SIMERT Digital'**
  String get loginLogoSemantica;

  /// Ayuda bajo la contraseña: cuántos caracteres faltan para el mínimo de 8. Plural ICU.
  ///
  /// In es, this message translates to:
  /// **'{faltan, plural, =0{Contraseña con la longitud mínima} =1{Falta 1 carácter} other{Faltan {faltan} caracteres}}'**
  String loginFaltanCaracteres(int faltan);

  /// Tarifa oficial de la Zona A (Ordenanza 050-2022) con formato de moneda del idioma.
  ///
  /// In es, this message translates to:
  /// **'Zona A (Centro Histórico): {tarifa} por hora, máximo 2 horas.'**
  String loginTarifaZonaA(double tarifa);

  /// Tooltip del botón y título de la pantalla que muestra la fuente Lato en todos los estilos del tema.
  ///
  /// In es, this message translates to:
  /// **'Muestra tipográfica'**
  String get loginMuestraTipografica;

  /// Encabezado de la columna con el peso normal de la fuente.
  ///
  /// In es, this message translates to:
  /// **'Regular (400)'**
  String get muestraRegular;

  /// Encabezado de la columna con el peso negrita real de la fuente.
  ///
  /// In es, this message translates to:
  /// **'Negrita (700)'**
  String get muestraNegrita;

  /// Frase de ejemplo que se repite en cada estilo de la muestra tipográfica.
  ///
  /// In es, this message translates to:
  /// **'Estaciona en Loja con tu sticker NFC'**
  String get muestraTexto;

  /// Nombre del modo de tema que sigue al teléfono.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get temaSistema;

  /// Nombre del modo de tema claro.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get temaClaro;

  /// Nombre del modo de tema oscuro.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get temaOscuro;

  /// Tooltip del botón de tema de la barra superior, con el modo actual.
  ///
  /// In es, this message translates to:
  /// **'Tema: {modo}'**
  String temaTooltip(String modo);

  /// Opción del menú de tema.
  ///
  /// In es, this message translates to:
  /// **'Tema {modo}'**
  String temaOpcion(String modo);

  /// Tooltip del selector de idioma con la opción actual.
  ///
  /// In es, this message translates to:
  /// **'Idioma: {idioma}'**
  String idiomaTooltip(String idioma);

  /// Opción del selector de idioma que sigue el idioma configurado en el teléfono.
  ///
  /// In es, this message translates to:
  /// **'Idioma del teléfono'**
  String get idiomaTelefono;

  /// Opción del selector de idioma. Se escribe en su propio idioma, no se traduce.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get idiomaEspanol;

  /// Opción del selector de idioma. Se escribe en su propio idioma, no se traduce.
  ///
  /// In es, this message translates to:
  /// **'English'**
  String get idiomaIngles;

  /// Botón de la cabecera del inicio que abre la cuenta.
  ///
  /// In es, this message translates to:
  /// **'Mi cuenta'**
  String get inicioMiCuenta;

  /// Botón del inicio cuando ya hay un parqueo activo.
  ///
  /// In es, this message translates to:
  /// **'Ver mi parqueo'**
  String get inicioVerMiParqueo;

  /// Título de la hoja para cambiar de vehículo.
  ///
  /// In es, this message translates to:
  /// **'Elige el vehículo para parquear'**
  String get inicioElegirVehiculo;

  /// Pie del mapa del inicio sin GPS.
  ///
  /// In es, this message translates to:
  /// **'Activa la ubicación para ver tu zona'**
  String get inicioUbicacionApagada;

  /// Pie del mapa mientras se buscan los tramos.
  ///
  /// In es, this message translates to:
  /// **'Buscando tu zona…'**
  String get inicioBuscandoZona;

  /// Pie del mapa dentro de una geocerca.
  ///
  /// In es, this message translates to:
  /// **'Estás dentro de una zona tarifada'**
  String get inicioDentroZona;

  /// Pie del mapa fuera de las geocercas.
  ///
  /// In es, this message translates to:
  /// **'No estás en una zona tarifada'**
  String get inicioFueraZona;

  /// Pie del mapa mientras llega el GPS.
  ///
  /// In es, this message translates to:
  /// **'Ubicando tu teléfono…'**
  String get inicioUbicando;

  /// Título de la cabecera de la pestaña Saldo.
  ///
  /// In es, this message translates to:
  /// **'Saldo'**
  String get saldoTitulo;

  /// Botón amarillo de recarga con el monto elegido.
  ///
  /// In es, this message translates to:
  /// **'Recargar {monto}'**
  String saldoRecargarMonto(String monto);

  /// Ayuda bajo el botón de recarga en modo demostración.
  ///
  /// In es, this message translates to:
  /// **'Modo demo: la orden se acredita sola en unos segundos, como si el banco hubiera confirmado la transferencia.'**
  String get saldoDemoAyuda;

  /// Orden pendiente con el backend real.
  ///
  /// In es, this message translates to:
  /// **'Te avisaremos cuando el banco confirme la transferencia.'**
  String get saldoEsperandoBanco;

  /// Orden pendiente en modo demostración.
  ///
  /// In es, this message translates to:
  /// **'Simulando la confirmación del banco…'**
  String get saldoSimulandoBanco;

  /// Botón tras una orden acreditada o vencida.
  ///
  /// In es, this message translates to:
  /// **'Hacer otra recarga'**
  String get saldoOtraRecarga;

  /// Ejemplo dentro del campo de observación.
  ///
  /// In es, this message translates to:
  /// **'Ej.: vehículo frente al local 12-34.'**
  String get verificacionObservacionEjemplo;

  /// Detalle de la cabecera SIN SESIÓN.
  ///
  /// In es, this message translates to:
  /// **'El vehículo no tiene un parqueo pagado'**
  String get verificacionSinParqueo;

  /// Enlace del login que activa el servidor simulado.
  ///
  /// In es, this message translates to:
  /// **'Probar en modo demostración'**
  String get demoProbar;

  /// Título del aviso del modo demostración.
  ///
  /// In es, this message translates to:
  /// **'Modo demostración'**
  String get demoTitulo;

  /// Cuentas sembradas del modo demostración.
  ///
  /// In es, this message translates to:
  /// **'Servidor, NFC, GPS y cámara simulados. Los datos se pierden al salir. Contraseña de todas las cuentas: {contrasena}.\n• Conductor: {conductor} (María)\n• Controlador: {controlador} (Carlos)'**
  String demoDescripcion(
    String contrasena,
    String conductor,
    String controlador,
  );

  /// Enlace para volver al backend real.
  ///
  /// In es, this message translates to:
  /// **'Salir del modo demo'**
  String get demoSalir;

  /// No description provided for @boletaFotosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Fotos de la boleta (Art. 14)'**
  String get boletaFotosTitulo;

  /// No description provided for @boletaFotosConteo.
  ///
  /// In es, this message translates to:
  /// **'{tomadas} de {total} fotos'**
  String boletaFotosConteo(int tomadas, int total);

  /// No description provided for @boletaFaltanFotos.
  ///
  /// In es, this message translates to:
  /// **'Faltan {faltan} fotos para completar la boleta'**
  String boletaFaltanFotos(int faltan);

  /// No description provided for @boletaCompleta.
  ///
  /// In es, this message translates to:
  /// **'Boleta completa con las 3 fotos'**
  String get boletaCompleta;

  /// No description provided for @boletaNumero.
  ///
  /// In es, this message translates to:
  /// **'Boleta {numero}'**
  String boletaNumero(String numero);

  /// No description provided for @boletaPlazo.
  ///
  /// In es, this message translates to:
  /// **'Pagar o impugnar hasta el {fecha}'**
  String boletaPlazo(String fecha);

  /// No description provided for @boletaFotoIncumplimiento.
  ///
  /// In es, this message translates to:
  /// **'Foto del incumplimiento'**
  String get boletaFotoIncumplimiento;

  /// No description provided for @boletaFotoVehiculo.
  ///
  /// In es, this message translates to:
  /// **'Foto del vehículo con la placa'**
  String get boletaFotoVehiculo;

  /// No description provided for @boletaFotoFijada.
  ///
  /// In es, this message translates to:
  /// **'Foto de la boleta colocada'**
  String get boletaFotoFijada;

  /// No description provided for @boletaSinRegistroTitulo.
  ///
  /// In es, this message translates to:
  /// **'Vehículo sin ocupación registrada'**
  String get boletaSinRegistroTitulo;

  /// No description provided for @boletaSinRegistroTexto.
  ///
  /// In es, this message translates to:
  /// **'El conductor no registró la ocupación del espacio. Puedes emitir la boleta por no registro (Art. 15).'**
  String get boletaSinRegistroTexto;

  /// No description provided for @boletaEmitirSinRegistro.
  ///
  /// In es, this message translates to:
  /// **'Emitir boleta por no registro'**
  String get boletaEmitirSinRegistro;

  /// No description provided for @boletaExonerado.
  ///
  /// In es, this message translates to:
  /// **'Exonerado por discapacidad · {beneficiario}'**
  String boletaExonerado(String beneficiario);

  /// No description provided for @boletaExoneradoTexto.
  ///
  /// In es, this message translates to:
  /// **'Salvoconducto {codigo}. No se emite boleta (Art. 8).'**
  String boletaExoneradoTexto(String codigo);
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
