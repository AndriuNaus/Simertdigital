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
  String get iniciarParqueo => 'Iniciar parqueo';

  @override
  String get inicioMarca => 'SIMERT DIGITAL · LOJA';

  @override
  String inicioSaludo(String nombre) {
    return 'Hola, $nombre';
  }

  @override
  String inicioNecesitaSticker(String placa) {
    return 'Para parquear, $placa necesita un sticker NFC activo.';
  }

  @override
  String get inicioSaldoDisponible => 'Saldo disponible';

  @override
  String get inicioRecargar => 'Recargar';

  @override
  String inicioVehiculoConSticker(String descripcion) {
    return '$descripcion · Sticker activo';
  }

  @override
  String inicioVehiculoSinSticker(String descripcion) {
    return '$descripcion · Sin sticker activo';
  }

  @override
  String get inicioCambiar => 'Cambiar';

  @override
  String get inicioRegistraVehiculo => 'Registra tu vehículo';

  @override
  String get inicioRegistraVehiculoAyuda =>
      'Ingresa la placa y escanea una sola vez el sticker NFC del parabrisas. Después parqueas solo con tu ubicación.';

  @override
  String get inicioRegistrarMiVehiculo => 'Registrar mi vehículo';

  @override
  String inicioParqueoActivo(String placa) {
    return 'Parqueo activo · $placa';
  }

  @override
  String inicioParqueoActivoDetalle(String zona, String tramo, String hora) {
    return 'Zona $zona · $tramo\nVence a las $hora';
  }

  @override
  String get inicioZonasTarifadas => 'Zonas tarifadas';

  @override
  String inicioTarifaZona(
    String zona,
    String tarifa,
    int bloque,
    String maximo,
  ) {
    return 'Zona $zona · $tarifa/$bloque min · máx. $maximo';
  }

  @override
  String get inicioMargenGps =>
      'Al iniciar se valida tu ubicación GPS (margen de 15 m).';

  @override
  String get saldoMontoInvalido => 'Elige un monto entre \$1.00 y \$500.00.';

  @override
  String saldoRecargaAcreditada(String codigo, String monto) {
    return 'Recarga $codigo acreditada: $monto.';
  }

  @override
  String get saldoVirtualDisponible => 'Saldo virtual disponible';

  @override
  String get saldoRecargarSaldo => 'Recargar saldo';

  @override
  String get saldoOtroMonto => 'Otro monto (USD)';

  @override
  String get saldoRangoMonto => 'Entre \$1.00 y \$500.00';

  @override
  String get saldoGenerarOrden => 'Generar orden de recarga';

  @override
  String saldoGenerarOrdenDe(String monto) {
    return 'Generar orden de $monto';
  }

  @override
  String get saldoInstruccionesTransferencia =>
      'Transfiere el monto a la cuenta de recaudación del proyecto con el código de la orden en el concepto. Se acredita al conciliar el correo del banco (Banco de Loja, Pichincha o Guayaquil).';

  @override
  String get saldoHistorial => 'Historial';

  @override
  String get saldoVerTodo => 'Ver todo';

  @override
  String get saldoSinMovimientos => 'Aún no tienes movimientos.';

  @override
  String get saldoOrdenPendiente => 'Pendiente de pago';

  @override
  String get saldoOrdenAcreditada => 'Acreditada';

  @override
  String get saldoOrdenExpirada => 'Expirada';

  @override
  String get saldoOrdenAnulada => 'Anulada';

  @override
  String saldoOrdenTitulo(String estado) {
    return 'Orden de recarga · $estado';
  }

  @override
  String get saldoCodigoConcepto => 'Código para el concepto';

  @override
  String get saldoCopiarCodigo => 'Copiar código';

  @override
  String get saldoCodigoCopiado => 'Código copiado.';

  @override
  String saldoOrdenMontoVence(String monto, String fecha) {
    return 'Monto: $monto · vence $fecha';
  }

  @override
  String get saldoActualizarEstado => 'Actualizar estado';

  @override
  String get saldoHistorialMovimientos => 'Historial de movimientos';

  @override
  String get saldoCargarMas => 'Cargar más';

  @override
  String get verificacionTitulo => 'Resultado de verificación';

  @override
  String get verificacionSiguiente => 'Verificar siguiente vehículo';

  @override
  String verificacionQuedan(int minutos, String hora) {
    String _temp0 = intl.Intl.pluralLogic(
      minutos,
      locale: localeName,
      other: 'Quedan $minutos min',
      one: 'Queda 1 min',
    );
    return '$_temp0 · vence $hora';
  }

  @override
  String verificacionEnGracia(String hora) {
    return 'Venció a las $hora · dentro de los 15 min de gracia';
  }

  @override
  String verificacionVencido(String duracion, String hora) {
    return 'Venció hace $duracion · a las $hora';
  }

  @override
  String get verificacionMetodoNfc => 'Sticker leído por NFC';

  @override
  String get verificacionMetodoCodigo => 'Búsqueda por código impreso';

  @override
  String get verificacionMetodoPlaca => 'Búsqueda por placa';

  @override
  String get verificacionVehiculo => 'Vehículo';

  @override
  String get verificacionZona => 'Zona';

  @override
  String get verificacionInicio => 'Inicio';

  @override
  String get verificacionTiempoReservado => 'Tiempo reservado';

  @override
  String get verificacionSinCamara => 'No se pudo abrir la cámara.';

  @override
  String verificacionNovedadRegistradaMensaje(String monto) {
    return 'Novedad registrada: $monto.';
  }

  @override
  String get verificacionCepo => 'cepo';

  @override
  String get verificacionGrua => 'grúa';

  @override
  String verificacionSancionSugerida(
    String monto,
    String medidas,
    int minutos,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      minutos,
      locale: localeName,
      other: '$minutos min excedidos',
      one: '1 min excedido',
    );
    return 'Sanción sugerida: $monto$medidas · $_temp0';
  }

  @override
  String get verificacionObservacion => 'Observación (opcional)';

  @override
  String verificacionNovedadRegistrada(String monto) {
    return 'Novedad registrada · $monto';
  }

  @override
  String get verificacionConFoto => 'Con foto de evidencia';

  @override
  String get verificacionFaltaFoto => 'Falta subir la foto';

  @override
  String get verificacionSinFoto => 'Sin foto de evidencia';

  @override
  String get verificacionAdjuntarFoto => 'Adjuntar foto de evidencia';

  @override
  String verificacionFotoLista(String archivo) {
    return 'Foto lista · $archivo';
  }

  @override
  String get verificacionSubirFoto => 'Subir foto';

  @override
  String get verificacionRegistrarNovedad => 'Registrar novedad';

  @override
  String get verificacionOmitir => 'Omitir y verificar siguiente';

  @override
  String get loginMunicipio => 'Municipio de Loja';

  @override
  String get loginMarca => 'SIMERT Digital';

  @override
  String get loginLema =>
      'Estaciona con tu sticker NFC. Sin tarjetas de cartón.';

  @override
  String get loginConductor => 'Conductor';

  @override
  String get loginControlador => 'Controlador';

  @override
  String get loginCedula => 'Cédula';

  @override
  String get loginCedulaInvalida => 'Ingresa tu cédula (10 a 13 dígitos).';

  @override
  String get loginContrasena => 'Contraseña';

  @override
  String get loginMostrar => 'Mostrar';

  @override
  String get loginOcultar => 'Ocultar';

  @override
  String get loginContrasenaCorta =>
      'La contraseña tiene al menos 8 caracteres.';

  @override
  String get loginIngresar => 'Ingresar';

  @override
  String get loginOlvidaste => '¿Olvidaste tu contraseña?';

  @override
  String get loginAyudaConductor =>
      'Activa la ubicación de tu teléfono para registrar tu parqueo. El NFC solo se usa una vez, al vincular tu sticker.';

  @override
  String get loginAyudaControlador =>
      'Las cuentas de controlador las crea la Dirección de Tránsito. Activa el NFC para leer los stickers.';

  @override
  String get loginSinCuenta => '¿Aún no tienes cuenta?';

  @override
  String get loginRegistrate => 'Regístrate';

  @override
  String get loginPie => 'Dirección de Tránsito · Municipio de Loja';

  @override
  String get loginLogoSemantica => 'Logotipo de SIMERT Digital';

  @override
  String loginFaltanCaracteres(int faltan) {
    String _temp0 = intl.Intl.pluralLogic(
      faltan,
      locale: localeName,
      other: 'Faltan $faltan caracteres',
      one: 'Falta 1 carácter',
      zero: 'Contraseña con la longitud mínima',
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

    return 'Zona A (Centro Histórico): $tarifaString por hora, máximo 2 horas.';
  }

  @override
  String get loginMuestraTipografica => 'Muestra tipográfica';

  @override
  String get muestraRegular => 'Regular (400)';

  @override
  String get muestraNegrita => 'Negrita (700)';

  @override
  String get muestraTexto => 'Estaciona en Loja con tu sticker NFC';

  @override
  String get temaSistema => 'Sistema';

  @override
  String get temaClaro => 'Claro';

  @override
  String get temaOscuro => 'Oscuro';

  @override
  String temaTooltip(String modo) {
    return 'Tema: $modo';
  }

  @override
  String temaOpcion(String modo) {
    return 'Tema $modo';
  }

  @override
  String idiomaTooltip(String idioma) {
    return 'Idioma: $idioma';
  }

  @override
  String get idiomaTelefono => 'Idioma del teléfono';

  @override
  String get idiomaEspanol => 'Español';

  @override
  String get idiomaIngles => 'English';

  @override
  String get inicioMiCuenta => 'Mi cuenta';

  @override
  String get inicioVerMiParqueo => 'Ver mi parqueo';

  @override
  String get inicioElegirVehiculo => 'Elige el vehículo para parquear';

  @override
  String get inicioUbicacionApagada => 'Activa la ubicación para ver tu zona';

  @override
  String get inicioBuscandoZona => 'Buscando tu zona…';

  @override
  String get inicioDentroZona => 'Estás dentro de una zona tarifada';

  @override
  String get inicioFueraZona => 'No estás en una zona tarifada';

  @override
  String get inicioUbicando => 'Ubicando tu teléfono…';

  @override
  String get saldoTitulo => 'Saldo';

  @override
  String saldoRecargarMonto(String monto) {
    return 'Recargar $monto';
  }

  @override
  String get saldoDemoAyuda =>
      'Modo demo: la orden se acredita sola en unos segundos, como si el banco hubiera confirmado la transferencia.';

  @override
  String get saldoEsperandoBanco =>
      'Te avisaremos cuando el banco confirme la transferencia.';

  @override
  String get saldoSimulandoBanco => 'Simulando la confirmación del banco…';

  @override
  String get saldoOtraRecarga => 'Hacer otra recarga';

  @override
  String get verificacionObservacionEjemplo =>
      'Ej.: vehículo frente al local 12-34.';

  @override
  String get verificacionSinParqueo => 'El vehículo no tiene un parqueo pagado';

  @override
  String get demoProbar => 'Probar en modo demostración';

  @override
  String get demoTitulo => 'Modo demostración';

  @override
  String demoDescripcion(
    String contrasena,
    String conductor,
    String controlador,
  ) {
    return 'Servidor, NFC, GPS y cámara simulados. Los datos se pierden al salir. Contraseña de todas las cuentas: $contrasena.\n• Conductor: $conductor (María)\n• Controlador: $controlador (Carlos)';
  }

  @override
  String get demoSalir => 'Salir del modo demo';

  @override
  String get boletaFotosTitulo => 'Fotos de la boleta (Art. 14)';

  @override
  String boletaFotosConteo(int tomadas, int total) {
    return '$tomadas de $total fotos';
  }

  @override
  String boletaFaltanFotos(int faltan) {
    return 'Faltan $faltan fotos para completar la boleta';
  }

  @override
  String get boletaCompleta => 'Boleta completa con las 3 fotos';

  @override
  String boletaNumero(String numero) {
    return 'Boleta $numero';
  }

  @override
  String boletaPlazo(String fecha) {
    return 'Pagar o impugnar hasta el $fecha';
  }

  @override
  String get boletaFotoIncumplimiento => 'Foto del incumplimiento';

  @override
  String get boletaFotoVehiculo => 'Foto del vehículo con la placa';

  @override
  String get boletaFotoFijada => 'Foto de la boleta colocada';

  @override
  String get boletaSinRegistroTitulo => 'Vehículo sin ocupación registrada';

  @override
  String get boletaSinRegistroTexto =>
      'El conductor no registró la ocupación del espacio. Puedes emitir la boleta por no registro (Art. 15).';

  @override
  String get boletaEmitirSinRegistro => 'Emitir boleta por no registro';

  @override
  String boletaExonerado(String beneficiario) {
    return 'Exonerado por discapacidad · $beneficiario';
  }

  @override
  String boletaExoneradoTexto(String codigo) {
    return 'Salvoconducto $codigo. No se emite boleta (Art. 8).';
  }
}
