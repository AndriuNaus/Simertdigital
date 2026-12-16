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
  String get iniciarParqueo => 'Start parking';

  @override
  String get inicioMarca => 'SIMERT DIGITAL · LOJA';

  @override
  String inicioSaludo(String nombre) {
    return 'Hi, $nombre';
  }

  @override
  String inicioNecesitaSticker(String placa) {
    return 'To park, $placa needs an active NFC sticker.';
  }

  @override
  String get inicioSaldoDisponible => 'Available balance';

  @override
  String get inicioRecargar => 'Top up';

  @override
  String inicioVehiculoConSticker(String descripcion) {
    return '$descripcion · Active sticker';
  }

  @override
  String inicioVehiculoSinSticker(String descripcion) {
    return '$descripcion · No active sticker';
  }

  @override
  String get inicioCambiar => 'Change';

  @override
  String get inicioRegistraVehiculo => 'Register your vehicle';

  @override
  String get inicioRegistraVehiculoAyuda =>
      'Enter the plate and scan the windshield NFC sticker just once. After that you park using only your location.';

  @override
  String get inicioRegistrarMiVehiculo => 'Register my vehicle';

  @override
  String inicioParqueoActivo(String placa) {
    return 'Active parking · $placa';
  }

  @override
  String inicioParqueoActivoDetalle(String zona, String tramo, String hora) {
    return 'Zone $zona · $tramo\nExpires at $hora';
  }

  @override
  String get inicioZonasTarifadas => 'Paid parking zones';

  @override
  String inicioTarifaZona(
    String zona,
    String tarifa,
    int bloque,
    String maximo,
  ) {
    return 'Zone $zona · $tarifa/$bloque min · max. $maximo';
  }

  @override
  String get inicioMargenGps =>
      'When you start, your GPS location is checked (15 m margin).';

  @override
  String get saldoMontoInvalido =>
      'Choose an amount between \$1.00 and \$500.00.';

  @override
  String saldoRecargaAcreditada(String codigo, String monto) {
    return 'Top-up $codigo credited: $monto.';
  }

  @override
  String get saldoVirtualDisponible => 'Available virtual balance';

  @override
  String get saldoRecargarSaldo => 'Top up balance';

  @override
  String get saldoOtroMonto => 'Other amount (USD)';

  @override
  String get saldoRangoMonto => 'Between \$1.00 and \$500.00';

  @override
  String get saldoGenerarOrden => 'Create top-up order';

  @override
  String saldoGenerarOrdenDe(String monto) {
    return 'Create $monto order';
  }

  @override
  String get saldoInstruccionesTransferencia =>
      'Transfer the amount to the project\'s collection account with the order code as the reference. It is credited when the bank email is reconciled (Banco de Loja, Pichincha or Guayaquil).';

  @override
  String get saldoHistorial => 'History';

  @override
  String get saldoVerTodo => 'See all';

  @override
  String get saldoSinMovimientos => 'You have no transactions yet.';

  @override
  String get saldoOrdenPendiente => 'Awaiting payment';

  @override
  String get saldoOrdenAcreditada => 'Credited';

  @override
  String get saldoOrdenExpirada => 'Expired';

  @override
  String get saldoOrdenAnulada => 'Cancelled';

  @override
  String saldoOrdenTitulo(String estado) {
    return 'Top-up order · $estado';
  }

  @override
  String get saldoCodigoConcepto => 'Code for the reference';

  @override
  String get saldoCopiarCodigo => 'Copy code';

  @override
  String get saldoCodigoCopiado => 'Code copied.';

  @override
  String saldoOrdenMontoVence(String monto, String fecha) {
    return 'Amount: $monto · expires $fecha';
  }

  @override
  String get saldoActualizarEstado => 'Refresh status';

  @override
  String get saldoHistorialMovimientos => 'Transaction history';

  @override
  String get saldoCargarMas => 'Load more';

  @override
  String get verificacionTitulo => 'Check result';

  @override
  String get verificacionSiguiente => 'Check next vehicle';

  @override
  String verificacionQuedan(int minutos, String hora) {
    String _temp0 = intl.Intl.pluralLogic(
      minutos,
      locale: localeName,
      other: '$minutos min left',
      one: '1 min left',
    );
    return '$_temp0 · expires $hora';
  }

  @override
  String verificacionEnGracia(String hora) {
    return 'Expired at $hora · within the 15 min grace period';
  }

  @override
  String verificacionVencido(String duracion, String hora) {
    return 'Expired $duracion ago · at $hora';
  }

  @override
  String get verificacionMetodoNfc => 'Sticker read by NFC';

  @override
  String get verificacionMetodoCodigo => 'Search by printed code';

  @override
  String get verificacionMetodoPlaca => 'Search by plate';

  @override
  String get verificacionVehiculo => 'Vehicle';

  @override
  String get verificacionZona => 'Zone';

  @override
  String get verificacionInicio => 'Start';

  @override
  String get verificacionTiempoReservado => 'Reserved time';

  @override
  String get verificacionSinCamara => 'The camera could not be opened.';

  @override
  String verificacionNovedadRegistradaMensaje(String monto) {
    return 'Violation recorded: $monto.';
  }

  @override
  String get verificacionCepo => 'wheel clamp';

  @override
  String get verificacionGrua => 'tow truck';

  @override
  String verificacionSancionSugerida(
    String monto,
    String medidas,
    int minutos,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      minutos,
      locale: localeName,
      other: '$minutos min over',
      one: '1 min over',
    );
    return 'Suggested fine: $monto$medidas · $_temp0';
  }

  @override
  String get verificacionObservacion => 'Note (optional)';

  @override
  String verificacionNovedadRegistrada(String monto) {
    return 'Violation recorded · $monto';
  }

  @override
  String get verificacionConFoto => 'With photo evidence';

  @override
  String get verificacionFaltaFoto => 'Photo not uploaded yet';

  @override
  String get verificacionSinFoto => 'No photo evidence';

  @override
  String get verificacionAdjuntarFoto => 'Attach photo evidence';

  @override
  String verificacionFotoLista(String archivo) {
    return 'Photo ready · $archivo';
  }

  @override
  String get verificacionSubirFoto => 'Upload photo';

  @override
  String get verificacionRegistrarNovedad => 'Record violation';

  @override
  String get verificacionOmitir => 'Skip and check next';

  @override
  String get loginMunicipio => 'Municipality of Loja';

  @override
  String get loginMarca => 'SIMERT Digital';

  @override
  String get loginLema => 'Park with your NFC sticker. No paper cards.';

  @override
  String get loginConductor => 'Driver';

  @override
  String get loginControlador => 'Inspector';

  @override
  String get loginCedula => 'ID number';

  @override
  String get loginCedulaInvalida => 'Enter your ID number (10 to 13 digits).';

  @override
  String get loginContrasena => 'Password';

  @override
  String get loginMostrar => 'Show';

  @override
  String get loginOcultar => 'Hide';

  @override
  String get loginContrasenaCorta => 'The password has at least 8 characters.';

  @override
  String get loginIngresar => 'Log in';

  @override
  String get loginOlvidaste => 'Forgot your password?';

  @override
  String get loginAyudaConductor =>
      'Turn on your phone\'s location to register your parking. NFC is only used once, when you link your sticker.';

  @override
  String get loginAyudaControlador =>
      'Inspector accounts are created by the Transit Department. Turn on NFC to read the stickers.';

  @override
  String get loginSinCuenta => 'Don\'t have an account yet?';

  @override
  String get loginRegistrate => 'Sign up';

  @override
  String get loginPie => 'Transit Department · Municipality of Loja';

  @override
  String get loginLogoSemantica => 'SIMERT Digital logo';

  @override
  String loginFaltanCaracteres(int faltan) {
    String _temp0 = intl.Intl.pluralLogic(
      faltan,
      locale: localeName,
      other: '$faltan characters to go',
      one: '1 character to go',
      zero: 'Password meets the minimum length',
    );
    return '$_temp0';
  }

  @override
  String loginTarifaZonaA(double tarifa) {
    final intl.NumberFormat tarifaNumberFormat = intl.NumberFormat.currency(
      locale: localeName,
      symbol: '\$',
      decimalDigits: 2,
    );
    final String tarifaString = tarifaNumberFormat.format(tarifa);

    return 'Zone A (Historic Center): $tarifaString per hour, up to 2 hours.';
  }

  @override
  String get loginMuestraTipografica => 'Type specimen';

  @override
  String get muestraRegular => 'Regular (400)';

  @override
  String get muestraNegrita => 'Bold (700)';

  @override
  String get muestraTexto => 'Park in Loja with your NFC sticker';

  @override
  String get temaSistema => 'System';

  @override
  String get temaClaro => 'Light';

  @override
  String get temaOscuro => 'Dark';

  @override
  String temaTooltip(String modo) {
    return 'Theme: $modo';
  }

  @override
  String temaOpcion(String modo) {
    return '$modo theme';
  }

  @override
  String idiomaTooltip(String idioma) {
    return 'Language: $idioma';
  }

  @override
  String get idiomaTelefono => 'Phone language';

  @override
  String get idiomaEspanol => 'Español';

  @override
  String get idiomaIngles => 'English';

  @override
  String get inicioMiCuenta => 'My account';

  @override
  String get inicioVerMiParqueo => 'View my parking';

  @override
  String get inicioElegirVehiculo => 'Choose the vehicle to park';

  @override
  String get inicioUbicacionApagada => 'Turn on location to see your zone';

  @override
  String get inicioBuscandoZona => 'Looking for your zone…';

  @override
  String get inicioDentroZona => 'You are inside a paid parking zone';

  @override
  String get inicioFueraZona => 'You are not in a paid parking zone';

  @override
  String get inicioUbicando => 'Locating your phone…';

  @override
  String get saldoTitulo => 'Balance';

  @override
  String saldoRecargarMonto(String monto) {
    return 'Top up $monto';
  }

  @override
  String get saldoDemoAyuda =>
      'Demo mode: the order is credited automatically in a few seconds, as if the bank had confirmed the transfer.';

  @override
  String get saldoEsperandoBanco =>
      'We will let you know when the bank confirms the transfer.';

  @override
  String get saldoSimulandoBanco => 'Simulating the bank confirmation…';

  @override
  String get saldoOtraRecarga => 'Top up again';

  @override
  String get verificacionObservacionEjemplo =>
      'E.g.: vehicle in front of store 12-34.';

  @override
  String get verificacionSinParqueo => 'The vehicle has no paid parking';

  @override
  String get demoProbar => 'Try demo mode';

  @override
  String get demoTitulo => 'Demo mode';

  @override
  String demoDescripcion(
    String contrasena,
    String conductor,
    String controlador,
  ) {
    return 'Simulated server, NFC, GPS and camera. Data is lost when you leave. Password for every account: $contrasena.\n• Driver: $conductor (María)\n• Officer: $controlador (Carlos)';
  }

  @override
  String get demoSalir => 'Leave demo mode';

  @override
  String get boletaFotosTitulo => 'Ticket photos (Art. 14)';

  @override
  String boletaFotosConteo(int tomadas, int total) {
    return '$tomadas of $total photos';
  }

  @override
  String boletaFaltanFotos(int faltan) {
    return '$faltan photos missing to complete the ticket';
  }

  @override
  String get boletaCompleta => 'Ticket complete with all 3 photos';

  @override
  String boletaNumero(String numero) {
    return 'Ticket $numero';
  }

  @override
  String boletaPlazo(String fecha) {
    return 'Pay or appeal by $fecha';
  }

  @override
  String get boletaFotoIncumplimiento => 'Photo of the violation';

  @override
  String get boletaFotoVehiculo => 'Photo of the vehicle and plate';

  @override
  String get boletaFotoFijada => 'Photo of the posted ticket';

  @override
  String get boletaSinRegistroTitulo => 'Vehicle with no registered parking';

  @override
  String get boletaSinRegistroTexto =>
      'The driver did not register the parking. You can issue a no-registration ticket (Art. 15).';

  @override
  String get boletaEmitirSinRegistro => 'Issue no-registration ticket';

  @override
  String boletaExonerado(String beneficiario) {
    return 'Disability exemption · $beneficiario';
  }

  @override
  String boletaExoneradoTexto(String codigo) {
    return 'Safe-conduct $codigo. No ticket is issued (Art. 8).';
  }
}
