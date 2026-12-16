import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../servicios/lector_nfc.dart';

/// Servidor SIMERT en memoria para el **modo demostración**.
///
/// Implementa las rutas de `docs/openapi.yaml` v1.2.0 que usa la app con las
/// mismas reglas de negocio del backend (AGENTS.md §2): tarifas de la
/// Ordenanza (Zona A $0.50/h, máx. 2 h; Zona B $0.25/h, máx. 3 h), 15 min de
/// gracia, reserva del máximo al iniciar y reembolso al finalizar,
/// idempotencia, geocerca con margen y sanciones por minutos excedidos.
///
/// Se conecta como `HttpClientAdapter` de Dio, así que `SimertApi`, los
/// modelos y las pantallas son exactamente los mismos que con el backend
/// real. Los datos viven en memoria y se reinician al salir del modo demo.
class ServidorDemo implements HttpClientAdapter {
  ServidorDemo({
    DateTime Function()? reloj,
    this.latencia = const Duration(milliseconds: 420),
    this.segundosConciliacion = 6,
  }) : _reloj = reloj ?? DateTime.now {
    _sembrar();
  }

  static const String urlBase = 'https://demo.simert.loja.gob.ec/v1';

  final DateTime Function() _reloj;

  /// Retardo simulado de red.
  final Duration latencia;

  /// Segundos tras los que una orden `SIM-XXXX` se da por pagada (simula al
  /// worker que concilia el correo del banco).
  final int segundosConciliacion;

  final math.Random _azar = math.Random();
  static const Uuid _uuid = Uuid();

  DateTime get _ahora => _reloj().toUtc();

  // ------------------------------------------------------------------ Estado

  final List<Map<String, dynamic>> _usuarios = <Map<String, dynamic>>[];
  final Map<String, String> _contrasenas = <String, String>{};
  final Map<String, String> _accesos = <String, String>{};
  final Map<String, String> _refrescos = <String, String>{};
  final List<Map<String, dynamic>> _vehiculos = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> _stickers = <Map<String, dynamic>>[];
  final Map<String, int> _saldos = <String, int>{};
  final Map<String, List<Map<String, dynamic>>> _movimientos =
      <String, List<Map<String, dynamic>>>{};
  final List<Map<String, dynamic>> _ordenes = <Map<String, dynamic>>[];
  final List<_Sesion> _sesiones = <_Sesion>[];
  final List<Map<String, dynamic>> _verificaciones = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> _infracciones = <Map<String, dynamic>>[];
  int _numeroBoleta = 1040;
  final Map<String, ({String huella, int estado, Object cuerpo})>
  _idempotencia = <String, ({String huella, int estado, Object cuerpo})>{};
  final List<Map<String, dynamic>> _zonas = <Map<String, dynamic>>[];
  final List<_TramoDemo> _tramos = <_TramoDemo>[];

  /// Contadores del turno anteriores a la demo (para que el resumen se vea
  /// como el de un turno en curso).
  final Map<String, int> _baseTurno = <String, int>{
    'ACTIVO': 29,
    'EN_GRACIA': 1,
    'VENCIDO': 4,
    'SIN_SESION': 1,
  };

  late final DateTime _inicioTurno;
  String? _rolActual;
  int _indiceStickerControlador = 0;
  final List<String> _stickersParaControlador = <String>[];

  /// Dio listo para `SimertApi`.
  Dio crearDio() {
    return Dio(
      BaseOptions(
        baseUrl: urlBase,
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ),
    )..httpClientAdapter = this;
  }

  // ----------------------------------------------------------- Sembrado

  void _sembrar() {
    final DateTime ahora = _ahora;
    final DateTime horaLoja = ahora.subtract(const Duration(hours: 5));
    final DateTime inicioTurnoLoja = DateTime.utc(
      horaLoja.year,
      horaLoja.month,
      horaLoja.day,
      horaLoja.hour,
    ).subtract(const Duration(hours: 1));
    _inicioTurno = inicioTurnoLoja.add(const Duration(hours: 5));

    _zonas.addAll(<Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'aa000000-0000-4000-8000-00000000000a',
        'codigo': 'A',
        'nombre': 'Centro Histórico',
        'tarifa_hora_centavos': 50,
        'tarifa_bloque_centavos': 13,
        'bloque_minutos': 15,
        'maximo_minutos': 120,
        'gracia_minutos': 15,
      },
      <String, dynamic>{
        'id': 'bb000000-0000-4000-8000-00000000000b',
        'codigo': 'B',
        'nombre': 'Perímetro',
        'tarifa_hora_centavos': 25,
        'tarifa_bloque_centavos': 13,
        'bloque_minutos': 30,
        'maximo_minutos': 180,
        'gracia_minutos': 15,
      },
    ]);

    // Tramos aproximados del centro de Loja (rectángulos con el margen de
    // 15 m ya incluido). Es cartografía de demostración, no la oficial.
    _tramos.addAll(const <_TramoDemo>[
      _TramoDemo(
        id: '7c000000-0000-4000-8000-000000000001',
        zona: 'A',
        nombre: 'Calle Bolívar entre 10 de Agosto y Rocafuerte',
        desde: '10 de Agosto',
        hasta: 'Rocafuerte',
        cajones: 18,
        oeste: -79.20225,
        este: -79.20195,
        sur: -3.99780,
        norte: -3.99690,
      ),
      _TramoDemo(
        id: '7c000000-0000-4000-8000-000000000002',
        zona: 'A',
        nombre: 'Calle Sucre entre 10 de Agosto y Rocafuerte',
        desde: '10 de Agosto',
        hasta: 'Rocafuerte',
        cajones: 16,
        oeste: -79.20100,
        este: -79.20070,
        sur: -3.99780,
        norte: -3.99690,
      ),
      _TramoDemo(
        id: '7c000000-0000-4000-8000-000000000003',
        zona: 'A',
        nombre: 'Calle Bolívar entre Colón y José A. Eguiguren',
        desde: 'Colón',
        hasta: 'José Antonio Eguiguren',
        cajones: 20,
        oeste: -79.20225,
        este: -79.20195,
        sur: -3.99560,
        norte: -3.99470,
      ),
      _TramoDemo(
        id: '7c000000-0000-4000-8000-000000000004',
        zona: 'A',
        nombre: 'Calle 18 de Noviembre entre Ramón Pinto y Sucre',
        desde: 'Ramón Pinto',
        hasta: 'Sucre',
        cajones: 24,
        oeste: -79.20450,
        este: -79.20400,
        sur: -3.99520,
        norte: -3.99470,
      ),
      _TramoDemo(
        id: '7c000000-0000-4000-8000-000000000005',
        zona: 'A',
        nombre: 'Calle 10 de Agosto entre Bolívar y Sucre',
        desde: 'Bolívar',
        hasta: 'Sucre',
        cajones: 14,
        oeste: -79.20200,
        este: -79.20090,
        sur: -3.99700,
        norte: -3.99672,
      ),
      _TramoDemo(
        id: '7c000000-0000-4000-8000-000000000006',
        zona: 'B',
        nombre: 'Av. Universitaria entre Mercadillo y Azuay',
        desde: 'Mercadillo',
        hasta: 'Azuay',
        cajones: 22,
        oeste: -79.20640,
        este: -79.20610,
        sur: -4.00050,
        norte: -3.99950,
      ),
      _TramoDemo(
        id: '7c000000-0000-4000-8000-000000000007',
        zona: 'B',
        nombre: 'Av. 8 de Diciembre · Terminal Terrestre',
        desde: 'Terminal Terrestre',
        hasta: 'Av. Isidro Ayora',
        cajones: 30,
        oeste: -79.20440,
        este: -79.20410,
        sur: -3.97290,
        norte: -3.97200,
      ),
    ]);

    // Usuarios (contraseña de todos: simert2026).
    final String maria = _crearUsuario(
      identificacion: '1104567890',
      nombres: 'María José',
      apellidos: 'Jaramillo',
      email: 'maria.jaramillo@example.com',
      rol: 'CONDUCTOR',
    );
    final String jorge = _crearUsuario(
      identificacion: '1103344556',
      nombres: 'Jorge',
      apellidos: 'Ramírez',
      rol: 'CONDUCTOR',
    );
    final String carlos = _crearUsuario(
      identificacion: '1100000001',
      nombres: 'Carlos',
      apellidos: 'Jaramillo',
      email: 'carlos.jaramillo@loja.gob.ec',
      rol: 'CONTROLADOR',
    );

    // Vehículos de María (pantallas 3 y 9 del PDF).
    final String aveo = _crearVehiculo(
      maria,
      'LBC-1234',
      'Chevrolet',
      'Aveo',
      2019,
      'Plateado',
      creado: ahora.subtract(const Duration(days: 20)),
    );
    _crearSticker(aveo, '04:A2:7B:9C:11:60:80', 'LJ-7F3K-92QD');
    final String rio = _crearVehiculo(
      maria,
      'LCD-0587',
      'Kia',
      'Rio',
      2016,
      'Gris',
      creado: ahora.subtract(const Duration(days: 60)),
    );
    _crearSticker(
      rio,
      '04:5E:19:C2:7A:31:90',
      'LJ-2M8P-41XT',
      revocado: 'Sticker dañado',
    );

    // Vehículos de otros conductores para la fiscalización.
    final String swift = _crearVehiculo(
      jorge,
      'KAB-3021',
      'Suzuki',
      'Swift',
      2021,
      'Azul',
    );
    _crearSticker(swift, '04:71:3C:AA:52:18:6E', 'LJ-9Q4R-7TBW');
    // Reglamento SIMERT, Art. 8: salvoconducto por discapacidad.
    _vehiculo(swift)['exoneracion'] = <String, dynamic>{
      'tipo': 'DISCAPACIDAD',
      'salvoconducto_codigo': 'DMTT-2026-0042',
      'beneficiario': 'Jorge Ramírez',
      'vigente_hasta': null,
      'vigente': true,
    };
    final String yaris = _crearVehiculo(
      jorge,
      'PBA-4471',
      'Toyota',
      'Yaris',
      2018,
      'Blanco',
    );
    _crearSticker(yaris, '04:19:8D:E3:20:4B:C7', 'LJ-5H2K-8NVC');
    final String accent = _crearVehiculo(
      jorge,
      'LCB-0912',
      'Hyundai',
      'Accent',
      2015,
      'Rojo',
    );
    _crearSticker(accent, '04:C4:60:1F:9B:73:2A', 'LJ-6W3E-1PZM');
    final String sentra = _crearVehiculo(
      jorge,
      'GBA-2210',
      'Nissan',
      'Sentra',
      2020,
      'Negro',
    );
    _crearSticker(sentra, '04:88:27:5D:E1:0C:94', 'LJ-3A7F-6KQR');
    _stickersParaControlador.addAll(<String>[
      '04:71:3C:AA:52:18:6E', // ACTIVO
      '04:19:8D:E3:20:4B:C7', // VENCIDO
      '04:C4:60:1F:9B:73:2A', // SIN SESIÓN
      '04:88:27:5D:E1:0C:94', // EN GRACIA
    ]);

    // Sesiones de otros conductores (Zona A, máximo 2 h).
    _saldos[jorge] = 2000;
    _sesiones.addAll(<_Sesion>[
      _nuevaSesion(
        vehiculoId: swift,
        tramo: _tramos[0],
        inicio: ahora.subtract(const Duration(minutes: 78)),
      ),
      _nuevaSesion(
        vehiculoId: yaris,
        tramo: _tramos[1],
        inicio: ahora.subtract(const Duration(minutes: 120 + 38)),
      ),
      _nuevaSesion(
        vehiculoId: sentra,
        tramo: _tramos[2],
        inicio: ahora.subtract(const Duration(minutes: 120 + 6)),
      ),
    ]);

    // Billetera de María con historial (pantalla 8 del PDF). Con bloques de
    // 25 ¢ el saldo queda en $4.50.
    _saldos[maria] = 0;
    _movimientos[maria] = <Map<String, dynamic>>[];
    for (final ({
          int dias,
          int minutos,
          bool credito,
          int monto,
          String concepto,
          String referencia,
        })
        m
        in <
          ({
            int dias,
            int minutos,
            bool credito,
            int monto,
            String concepto,
            String referencia,
          })
        >[
          (
            dias: 7,
            minutos: 0,
            credito: true,
            monto: 500,
            concepto: 'RECARGA',
            referencia: 'SIM-8Q2D',
          ),
          (
            dias: 6,
            minutos: 0,
            credito: false,
            monto: 100,
            concepto: 'PARQUEO',
            referencia: 'Zona A · LBC-1234',
          ),
          (
            dias: 6,
            minutos: -75,
            credito: true,
            monto: 50,
            concepto: 'REEMBOLSO',
            referencia: 'Zona A · LBC-1234',
          ),
          (
            dias: 4,
            minutos: 0,
            credito: false,
            monto: 100,
            concepto: 'PARQUEO',
            referencia: 'Zona A · LBC-1234',
          ),
          (
            dias: 3,
            minutos: 0,
            credito: false,
            monto: 75,
            concepto: 'PARQUEO',
            referencia: 'Zona B · LBC-1234',
          ),
          (
            dias: 3,
            minutos: -50,
            credito: true,
            monto: 50,
            concepto: 'REEMBOLSO',
            referencia: 'Zona B · LBC-1234',
          ),
          (
            dias: 1,
            minutos: 0,
            credito: true,
            monto: 200,
            concepto: 'RECARGA',
            referencia: 'SIM-4F7K',
          ),
          (
            dias: 0,
            minutos: 180,
            credito: false,
            monto: 100,
            concepto: 'PARQUEO',
            referencia: 'Zona A · LBC-1234',
          ),
          (
            dias: 0,
            minutos: 95,
            credito: true,
            monto: 25,
            concepto: 'REEMBOLSO',
            referencia: 'Zona A · LBC-1234',
          ),
        ]) {
      _registrarMovimiento(
        maria,
        credito: m.credito,
        monto: m.monto,
        concepto: m.concepto,
        referencia: m.referencia,
        fecha: ahora.subtract(Duration(days: m.dias, minutes: m.minutos)),
      );
    }
    _reordenarMovimientos(maria);

    // Boleta por no registrar la ocupación del Aveo de María (Art. 6 y 11),
    // para la pantalla "Multas" del conductor.
    _infracciones.add(
      _nuevaInfraccion(
          controladorId: carlos,
          motivo: 'SIN_REGISTRO',
          placa: 'LBC-1234',
          vehiculoId: aveo,
          minutos: 0,
          monto: 300,
          cepo: false,
          grua: false,
          observacion: 'Estacionado sin registrar en Bolívar y Colón.',
          creada: ahora.subtract(const Duration(days: 2, hours: 3)),
        )
        ..['evidencias'] = <String>[
          'INCUMPLIMIENTO',
          'VEHICULO',
          'BOLETA_FIJADA',
        ],
    );

    // Verificaciones recientes del turno (pantalla 10 del PDF).
    _verificaciones.addAll(<Map<String, dynamic>>[
      _verificacion(
        vehiculoId: accent,
        placa: 'LCB-0912',
        metodo: 'NFC',
        estado: 'SIN_SESION',
        tramo: 'Bolívar y Colón',
        fecha: ahora.subtract(const Duration(minutes: 23)),
      ),
      _verificacion(
        vehiculoId: yaris,
        placa: 'PBA-4471',
        metodo: 'NFC',
        estado: 'VENCIDO',
        tramo: 'Sucre y 10 de Agosto',
        fecha: ahora.subtract(const Duration(minutes: 16)),
      ),
      _verificacion(
        vehiculoId: swift,
        placa: 'KAB-3021',
        metodo: 'NFC',
        estado: 'ACTIVO',
        tramo: 'Bolívar y Rocafuerte',
        fecha: ahora.subtract(const Duration(minutes: 11)),
      ),
    ]);
  }

  String _crearUsuario({
    required String identificacion,
    required String nombres,
    required String apellidos,
    required String rol,
    String? email,
    String contrasena = 'simert2026',
  }) {
    final String id = _uuid.v4();
    _usuarios.add(<String, dynamic>{
      'id': id,
      'identificacion': identificacion,
      'nombres': nombres,
      'apellidos': apellidos,
      'email': email,
      'rol': rol,
      'activo': true,
      'creado_en': _iso(_ahora.subtract(const Duration(days: 30))),
    });
    _contrasenas[id] = contrasena;
    _saldos[id] = 0;
    _movimientos[id] = <Map<String, dynamic>>[];
    return id;
  }

  String _crearVehiculo(
    String usuarioId,
    String placa,
    String marca,
    String modelo,
    int? anio,
    String? color, {
    DateTime? creado,
  }) {
    final String id = _uuid.v4();
    _vehiculos.add(<String, dynamic>{
      'id': id,
      'usuario_id': usuarioId,
      'placa': placa,
      'marca': marca,
      'modelo': modelo,
      'anio': anio,
      'color': color,
      'creado_en': _iso(creado ?? _ahora.subtract(const Duration(days: 10))),
    });
    return id;
  }

  Map<String, dynamic> _crearSticker(
    String vehiculoId,
    String uid,
    String codigo, {
    String? revocado,
  }) {
    final Map<String, dynamic> sticker = <String, dynamic>{
      'vehiculo_id': vehiculoId,
      'uid': uid,
      'codigo_impreso': codigo,
      'estado': revocado == null ? 'ACTIVO' : 'REVOCADO',
      'vinculado_en': _iso(_ahora.subtract(const Duration(days: 9))),
      'revocado_en': revocado == null
          ? null
          : _iso(_ahora.subtract(const Duration(days: 2))),
      'motivo_revocacion': revocado,
    };
    _stickers.add(sticker);
    return sticker;
  }

  _Sesion _nuevaSesion({
    required String vehiculoId,
    required _TramoDemo tramo,
    required DateTime inicio,
  }) {
    final Map<String, dynamic> zona = _zona(tramo.zona);
    final String exoneracion = _exoneracionVigente(_vehiculo(vehiculoId));
    final int maximoZona = zona['maximo_minutos'] as int;
    // Disp. Gral. Quinta: con discapacidad el máximo es 2 horas.
    final int maximo = exoneracion == 'DISCAPACIDAD'
        ? math.min(maximoZona, 120)
        : maximoZona;
    final int bloque = zona['bloque_minutos'] as int;
    final int tarifaHora = zona['tarifa_hora_centavos'] as int;
    return _Sesion(
      id: _uuid.v4(),
      vehiculoId: vehiculoId,
      tramo: tramo,
      inicio: inicio,
      vence: inicio.add(Duration(minutes: maximo)),
      maximoMinutos: maximo,
      bloqueMinutos: bloque,
      tarifaBloque: zona['tarifa_bloque_centavos'] as int,
      tarifaHora: tarifaHora,
      exoneracion: exoneracion,
      reservado: exoneracion == 'NINGUNA'
          ? costoFracciones(maximo ~/ bloque, tarifaHora, bloque)
          : 0,
    );
  }

  /// Reglamento SIMERT, Art. 12: N fracciones de 12,5 ¢ redondeadas una vez
  /// al centavo superior (13, 25, 38, 50 …). Igual que el backend.
  static int costoFracciones(int fracciones, int tarifaHora, int bloque) =>
      (fracciones * tarifaHora * bloque + 59) ~/ 60;

  String _exoneracionVigente(Map<String, dynamic> vehiculo) {
    final Object? exoneracion = vehiculo['exoneracion'];
    if (exoneracion is! Map || exoneracion['vigente'] != true) {
      return 'NINGUNA';
    }
    return exoneracion['tipo'] as String;
  }

  Map<String, dynamic> _verificacion({
    required String vehiculoId,
    required String placa,
    required String metodo,
    required String estado,
    String? tramo,
    DateTime? fecha,
  }) {
    return <String, dynamic>{
      'id': _uuid.v4(),
      'vehiculo_id': vehiculoId,
      'placa': placa,
      'metodo': metodo,
      'estado_fiscal': estado,
      'tramo_nombre': tramo,
      'creada_en': _iso(fecha ?? _ahora),
    };
  }

  void _registrarMovimiento(
    String usuarioId, {
    required bool credito,
    required int monto,
    required String concepto,
    String? referencia,
    DateTime? fecha,
  }) {
    final int saldo = (_saldos[usuarioId] ?? 0) + (credito ? monto : -monto);
    _saldos[usuarioId] = saldo;
    _movimientos.putIfAbsent(usuarioId, () => <Map<String, dynamic>>[]).insert(
      0,
      <String, dynamic>{
        'id': _uuid.v4(),
        'tipo': credito ? 'CREDITO' : 'DEBITO',
        'monto_centavos': monto,
        'saldo_resultante_centavos': saldo,
        'concepto': concepto,
        'referencia': referencia,
        'creado_en': _iso(fecha ?? _ahora),
      },
    );
  }

  /// Orden descendente por fecha y saldo resultante coherente.
  void _reordenarMovimientos(String usuarioId) {
    final List<Map<String, dynamic>> lista = _movimientos[usuarioId]!;
    lista.sort(
      (a, b) => (a['creado_en'] as String).compareTo(b['creado_en'] as String),
    );
    int saldo = 0;
    for (final Map<String, dynamic> m in lista) {
      final int monto = m['monto_centavos'] as int;
      saldo += m['tipo'] == 'CREDITO' ? monto : -monto;
      m['saldo_resultante_centavos'] = saldo;
    }
    _saldos[usuarioId] = saldo;
    final List<Map<String, dynamic>> descendente = lista.reversed.toList();
    lista
      ..clear()
      ..addAll(descendente);
  }

  // -------------------------------------------------- Sticker para el lector

  /// Lo que "lee" el NFC simulado: para el controlador, los stickers de los
  /// vehículos sembrados en ciclo; para el conductor, un sticker nuevo.
  LecturaSticker siguienteSticker() {
    if (_rolActual == 'CONTROLADOR' && _stickersParaControlador.isNotEmpty) {
      final String uid =
          _stickersParaControlador[_indiceStickerControlador %
              _stickersParaControlador.length];
      _indiceStickerControlador++;
      final Map<String, dynamic> sticker = _stickers.firstWhere(
        (s) => s['uid'] == uid,
      );
      return LecturaSticker(
        uid: uid,
        codigoImpreso: sticker['codigo_impreso'] as String,
      );
    }
    String uid;
    do {
      uid = <String>[
        '04',
        for (int i = 0; i < 6; i++)
          _azar.nextInt(256).toRadixString(16).padLeft(2, '0').toUpperCase(),
      ].join(':');
    } while (_stickers.any((s) => s['uid'] == uid));
    const String alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String bloque() => <String>[
      for (int i = 0; i < 4; i++) alfabeto[_azar.nextInt(alfabeto.length)],
    ].join();
    return LecturaSticker(
      uid: uid,
      codigoImpreso: 'LJ-${bloque()}-${bloque()}',
    );
  }

  // --------------------------------------------------------------- Adaptador

  @override
  Future<ResponseBody> fetch(
    RequestOptions opciones,
    Stream<Uint8List>? cuerpo,
    Future<void>? cancelacion,
  ) async {
    await Future<void>.delayed(latencia);
    ({int estado, Object cuerpo}) respuesta;
    try {
      _conciliarOrdenes();
      respuesta = _atender(opciones);
    } on _ErrorDemo catch (error) {
      respuesta = (estado: error.estado, cuerpo: error.sobre());
    }
    return ResponseBody.fromString(
      jsonEncode(respuesta.cuerpo),
      respuesta.estado,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}

  ({int estado, Object cuerpo}) _atender(RequestOptions o) {
    final String metodo = o.method.toUpperCase();
    final List<String> ruta = o.uri.path
        .replaceFirst('/v1', '')
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList();
    final Map<String, String> consulta = o.uri.queryParameters;

    switch ((metodo, ruta)) {
      case ('GET', ['health']):
        return _ok(<String, dynamic>{'estado': 'ok', 'base_datos': 'demo'});
      // ---- Auth
      case ('POST', ['auth', 'login']):
        return _login(_cuerpo(o));
      case ('POST', ['auth', 'registro']):
        return _registro(_cuerpo(o));
      case ('POST', ['auth', 'refresh']):
        return _refrescar(_cuerpo(o));
      case ('POST', ['auth', 'recuperacion']):
        return (
          estado: 202,
          cuerpo: <String, dynamic>{
            'mensaje': 'Si la cuenta existe, enviamos un enlace al correo.',
          },
        );
      case ('POST', ['auth', 'recuperacion', 'confirmar']):
        return _ok(<String, dynamic>{'mensaje': 'Contraseña actualizada.'});
      case ('GET', ['auth', 'me']):
        return _ok(_usuario(o));
      // ---- Catálogo
      case ('GET', ['zonas']):
        return _ok(<String, dynamic>{'items': _zonas});
      case ('GET', ['zonas', final String codigo, 'tramos']):
        return _ok(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            for (final _TramoDemo t in _tramos)
              if (t.zona == codigo) t.aJson(),
          ],
        });
      // ---- Vehículos
      case ('GET', ['vehiculos']):
        return _ok(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            for (final Map<String, dynamic> v in _vehiculos)
              if (v['usuario_id'] == _usuario(o)['id']) _vehiculoJson(v),
          ],
        });
      case ('POST', ['vehiculos']):
        return _crearVehiculoApi(o);
      case ('GET', ['vehiculos', final String id]):
        return _ok(_vehiculoJson(_vehiculoPropio(o, id)));
      case ('POST', ['vehiculos', final String id, 'nfc']):
        return _vincularNfc(o, id);
      // ---- Billetera
      case ('GET', ['billetera']):
        return _billetera(o);
      case ('GET', ['billetera', 'movimientos']):
        return _ok(
          _pagina(
            _movimientos[_usuario(o)['id']] ?? <Map<String, dynamic>>[],
            consulta,
          ),
        );
      case ('POST', ['billetera', 'recargas']):
        return _crearOrden(o);
      case ('GET', ['billetera', 'recargas', final String id]):
        return _obtenerOrden(o, id);
      // ---- Parqueo
      case ('POST', ['parqueos']):
        return _conIdempotencia(o, () => _iniciarParqueo(o));
      case ('GET', ['parqueos', 'activo']):
        return _parqueoActivo(o, consulta['vehiculo_id']);
      case ('GET', ['parqueos', final String id]):
        return _ok(_sesionJson(_sesionPropia(o, id)));
      case ('POST', ['parqueos', final String id, 'finalizar']):
        return _conIdempotencia(o, () => _finalizar(o, id));
      // ---- Fiscalización
      case ('GET', ['fiscalizacion', 'consulta']):
        return _consultaFiscal(o, consulta);
      case ('GET', ['fiscalizacion', 'resumen']):
        return _resumen(o);
      case ('GET', ['fiscalizacion', 'verificaciones']):
        _controlador(o);
        return _ok(
          _pagina(
            _verificaciones.toList()..sort(
              (a, b) => (b['creada_en'] as String).compareTo(
                a['creada_en'] as String,
              ),
            ),
            consulta,
          ),
        );
      case ('GET', ['fiscalizacion', 'infracciones']):
        return _ok(
          _pagina(<Map<String, dynamic>>[
            for (final Map<String, dynamic> i in _infraccionesDe(
              _controlador(o),
            ))
              _infraccionJson(i),
          ], consulta),
        );
      case ('POST', ['fiscalizacion', 'infracciones']):
        return _registrarInfraccion(o);
      case (
        'POST',
        ['fiscalizacion', 'infracciones', final String id, 'evidencia'],
      ):
        return _adjuntarEvidencia(o, id);
      // ---- Infracciones (Reglamento SIMERT)
      case ('GET', ['infracciones']):
        return _infraccionesPorPlaca(o, consulta);
      case ('POST', ['infracciones', final String id, 'pago']):
        return _conIdempotencia(o, () => _pagarInfraccion(o, id));
    }
    throw _ErrorDemo(
      404,
      'NO_ENCONTRADO',
      'La ruta $metodo /${ruta.join('/')} no existe en el modo demo.',
    );
  }

  // --------------------------------------------- Respuestas compuestas

  ({int estado, Object cuerpo}) _billetera(RequestOptions o) {
    final String usuarioId = _usuario(o)['id'] as String;
    final List<Map<String, dynamic>> movimientos =
        _movimientos[usuarioId] ?? <Map<String, dynamic>>[];
    return _ok(<String, dynamic>{
      'usuario_id': usuarioId,
      'saldo_centavos': _saldos[usuarioId] ?? 0,
      'actualizado_en': _iso(_ahora),
      'ultimos_movimientos': movimientos.take(5).toList(),
    });
  }

  ({int estado, Object cuerpo}) _obtenerOrden(RequestOptions o, String id) {
    final String usuarioId = _usuario(o)['id'] as String;
    final Map<String, dynamic> orden = _ordenes.firstWhere(
      (x) => x['id'] == id && x['usuario_id'] == usuarioId,
      orElse: () => throw const _ErrorDemo(
        404,
        'NO_ENCONTRADO',
        'No se encontró la orden de recarga.',
      ),
    );
    return _ok(_ordenJson(orden));
  }

  ({int estado, Object cuerpo}) _parqueoActivo(
    RequestOptions o,
    String? vehiculoId,
  ) {
    final String usuarioId = _usuario(o)['id'] as String;
    _Sesion? activa;
    for (final _Sesion s in _sesiones) {
      if (s.activa &&
          _vehiculo(s.vehiculoId)['usuario_id'] == usuarioId &&
          (vehiculoId == null || vehiculoId == s.vehiculoId)) {
        activa = s;
      }
    }
    return _ok(<String, dynamic>{
      'sesion': activa == null ? null : _sesionJson(activa),
    });
  }

  List<Map<String, dynamic>> _infraccionesDe(Map<String, dynamic> controlador) {
    return <Map<String, dynamic>>[
      for (final Map<String, dynamic> i in _infracciones.reversed)
        if (i['controlador_id'] == controlador['id']) i,
    ];
  }

  // -------------------------------------------------------------- Auth

  ({int estado, Object cuerpo}) _login(Map<String, dynamic> cuerpo) {
    final String identificacion = '${cuerpo['identificacion'] ?? ''}'.trim();
    final String contrasena = '${cuerpo['contrasena'] ?? ''}';
    final Map<String, dynamic>? usuario = _usuarios
        .where((u) => u['identificacion'] == identificacion)
        .firstOrNull;
    if (usuario == null || _contrasenas[usuario['id']] != contrasena) {
      throw const _ErrorDemo(
        401,
        'NO_AUTENTICADO',
        'Cédula o contraseña incorrectas.',
      );
    }
    return _ok(_emitirTokens(usuario));
  }

  ({int estado, Object cuerpo}) _registro(Map<String, dynamic> cuerpo) {
    final String identificacion = '${cuerpo['identificacion'] ?? ''}'.trim();
    if (!RegExp(r'^[0-9]{10,13}$').hasMatch(identificacion)) {
      throw const _ErrorDemo(
        422,
        'VALIDACION_INVALIDA',
        'La cédula debe tener entre 10 y 13 dígitos.',
      );
    }
    if (_usuarios.any((u) => u['identificacion'] == identificacion)) {
      throw const _ErrorDemo(
        409,
        'USUARIO_YA_REGISTRADO',
        'Ya existe una cuenta con esa cédula.',
      );
    }
    final String id = _crearUsuario(
      identificacion: identificacion,
      nombres: '${cuerpo['nombres'] ?? ''}'.trim(),
      apellidos: '${cuerpo['apellidos'] ?? ''}'.trim(),
      email: cuerpo['email'] as String?,
      rol: 'CONDUCTOR',
      contrasena: '${cuerpo['contrasena'] ?? ''}',
    );
    final Map<String, dynamic> usuario = _usuarios.firstWhere(
      (u) => u['id'] == id,
    );
    usuario['creado_en'] = _iso(_ahora);
    return (estado: 201, cuerpo: _emitirTokens(usuario));
  }

  ({int estado, Object cuerpo}) _refrescar(Map<String, dynamic> cuerpo) {
    final String? usuarioId = _refrescos.remove(cuerpo['refresh_token']);
    if (usuarioId == null) {
      throw const _ErrorDemo(
        401,
        'NO_AUTENTICADO',
        'El token no es válido o expiró.',
      );
    }
    return _ok(
      _emitirTokens(_usuarios.firstWhere((u) => u['id'] == usuarioId)),
    );
  }

  Map<String, dynamic> _emitirTokens(Map<String, dynamic> usuario) {
    final String acceso = 'demo-acceso-${_uuid.v4()}';
    final String refresco = 'demo-refresco-${_uuid.v4()}';
    _accesos[acceso] = usuario['id'] as String;
    _refrescos[refresco] = usuario['id'] as String;
    _rolActual = usuario['rol'] as String;
    return <String, dynamic>{
      'access_token': acceso,
      'refresh_token': refresco,
      'token_type': 'Bearer',
      'expira_en': _iso(_ahora.add(const Duration(hours: 8))),
      'usuario': usuario,
    };
  }

  Map<String, dynamic> _usuario(RequestOptions o) {
    String? valor;
    o.headers.forEach((clave, v) {
      if (clave.toLowerCase() == 'authorization') {
        valor = '$v';
      }
    });
    final String? token = valor?.replaceFirst('Bearer ', '');
    final String? id = token == null ? null : _accesos[token];
    if (id == null) {
      throw const _ErrorDemo(
        401,
        'NO_AUTENTICADO',
        'El token no es válido o expiró.',
      );
    }
    final Map<String, dynamic> usuario = _usuarios.firstWhere(
      (u) => u['id'] == id,
    );
    _rolActual = usuario['rol'] as String;
    return usuario;
  }

  Map<String, dynamic> _controlador(RequestOptions o) {
    final Map<String, dynamic> usuario = _usuario(o);
    if (usuario['rol'] != 'CONTROLADOR') {
      throw const _ErrorDemo(
        403,
        'SIN_PERMISO',
        'Esta operación requiere rol CONTROLADOR.',
      );
    }
    return usuario;
  }

  // ---------------------------------------------------------- Vehículos

  Map<String, dynamic> _vehiculo(String id) =>
      _vehiculos.firstWhere((v) => v['id'] == id);

  Map<String, dynamic> _vehiculoPropio(RequestOptions o, String id) {
    final String usuarioId = _usuario(o)['id'] as String;
    return _vehiculos.firstWhere(
      (v) => v['id'] == id && v['usuario_id'] == usuarioId,
      orElse: () => throw const _ErrorDemo(
        404,
        'NO_ENCONTRADO',
        'No se encontró el vehículo.',
      ),
    );
  }

  Map<String, dynamic>? _stickerDe(String vehiculoId) {
    Map<String, dynamic>? ultimo;
    for (final Map<String, dynamic> s in _stickers) {
      if (s['vehiculo_id'] == vehiculoId) {
        if (s['estado'] == 'ACTIVO') {
          return s;
        }
        ultimo = s;
      }
    }
    return ultimo;
  }

  Map<String, dynamic> _vehiculoJson(Map<String, dynamic> v) {
    final Map<String, dynamic> json = Map<String, dynamic>.of(v)
      ..remove('usuario_id');
    json['nfc'] = _stickerDe(v['id'] as String);
    return json;
  }

  ({int estado, Object cuerpo}) _crearVehiculoApi(RequestOptions o) {
    final String usuarioId = _usuario(o)['id'] as String;
    final Map<String, dynamic> cuerpo = _cuerpo(o);
    final String placa = '${cuerpo['placa'] ?? ''}'.toUpperCase();
    if (!RegExp(r'^[A-Z]{3}-[0-9]{3,4}$').hasMatch(placa)) {
      throw const _ErrorDemo(
        422,
        'VALIDACION_INVALIDA',
        'La placa debe tener el formato ABC-1234.',
      );
    }
    if (_vehiculos.any((v) => v['placa'] == placa)) {
      throw _ErrorDemo(
        409,
        'PLACA_YA_REGISTRADA',
        'La placa $placa ya está registrada.',
        <String, dynamic>{'placa': placa},
      );
    }
    final String id = _crearVehiculo(
      usuarioId,
      placa,
      '${cuerpo['marca'] ?? ''}',
      '${cuerpo['modelo'] ?? ''}',
      cuerpo['anio'] as int?,
      cuerpo['color'] as String?,
      creado: _ahora,
    );
    return (estado: 201, cuerpo: _vehiculoJson(_vehiculo(id)));
  }

  ({int estado, Object cuerpo}) _vincularNfc(RequestOptions o, String id) {
    final Map<String, dynamic> vehiculo = _vehiculoPropio(o, id);
    final Map<String, dynamic> cuerpo = _cuerpo(o);
    final String uid = '${cuerpo['uid'] ?? ''}';
    final String codigo = '${cuerpo['codigo_impreso'] ?? ''}';
    if (_stickers.any((s) => s['uid'] == uid && s['estado'] == 'ACTIVO')) {
      throw _ErrorDemo(
        409,
        'NFC_YA_VINCULADO',
        'El sticker $uid ya está vinculado a otro vehículo.',
        <String, dynamic>{'uid': uid},
      );
    }
    if (_stickerDe(id)?['estado'] == 'ACTIVO') {
      throw _ErrorDemo(
        409,
        'CONFLICTO',
        'El vehículo ${vehiculo['placa']} ya tiene un sticker activo.',
      );
    }
    final Map<String, dynamic> sticker = _crearSticker(id, uid, codigo);
    sticker['vinculado_en'] = _iso(_ahora);
    return (estado: 201, cuerpo: sticker);
  }

  // ---------------------------------------------------------- Billetera

  Map<String, dynamic> _ordenJson(Map<String, dynamic> orden) =>
      Map<String, dynamic>.of(orden)..remove('usuario_id');

  ({int estado, Object cuerpo}) _crearOrden(RequestOptions o) {
    final String usuarioId = _usuario(o)['id'] as String;
    final int monto = (_cuerpo(o)['monto_centavos'] as num?)?.toInt() ?? 0;
    if (monto < 100 || monto > 50000) {
      throw const _ErrorDemo(
        422,
        'VALIDACION_INVALIDA',
        r'El monto debe estar entre $1.00 y $500.00.',
      );
    }
    final Map<String, dynamic>? pendiente = _ordenes
        .where(
          (x) => x['usuario_id'] == usuarioId && x['estado'] == 'PENDIENTE',
        )
        .firstOrNull;
    if (pendiente != null) {
      throw _ErrorDemo(
        409,
        'CONFLICTO',
        'Ya tienes una orden de recarga pendiente (${pendiente['codigo']}).',
        <String, dynamic>{
          'orden_id': pendiente['id'],
          'codigo': pendiente['codigo'],
        },
      );
    }
    const String alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final String codigo =
        'SIM-${<String>[for (int i = 0; i < 4; i++) alfabeto[_azar.nextInt(alfabeto.length)]].join()}';
    final Map<String, dynamic> orden = <String, dynamic>{
      'id': _uuid.v4(),
      'usuario_id': usuarioId,
      'codigo': codigo,
      'monto_centavos': monto,
      'estado': 'PENDIENTE',
      'expira_en': _iso(_ahora.add(const Duration(hours: 24))),
      'creada_en': _iso(_ahora),
      'pagada_en': null,
    };
    _ordenes.add(orden);
    return (estado: 201, cuerpo: _ordenJson(orden));
  }

  /// Simula al `worker_pagos`: acredita las órdenes pendientes tras unos
  /// segundos, una sola vez (0 % doble acreditación).
  void _conciliarOrdenes() {
    for (final Map<String, dynamic> orden in _ordenes) {
      if (orden['estado'] != 'PENDIENTE') {
        continue;
      }
      final DateTime creada = DateTime.parse(orden['creada_en'] as String);
      if (_ahora.difference(creada).inSeconds >= segundosConciliacion) {
        orden['estado'] = 'PAGADA';
        orden['pagada_en'] = _iso(_ahora);
        _registrarMovimiento(
          orden['usuario_id'] as String,
          credito: true,
          monto: orden['monto_centavos'] as int,
          concepto: 'RECARGA',
          referencia: orden['codigo'] as String,
        );
      }
    }
  }

  // ------------------------------------------------------------ Parqueo

  Map<String, dynamic> _zona(String codigo) =>
      _zonas.firstWhere((z) => z['codigo'] == codigo);

  _Sesion _sesionPropia(RequestOptions o, String id) {
    final String usuarioId = _usuario(o)['id'] as String;
    return _sesiones.firstWhere(
      (s) => s.id == id && _vehiculo(s.vehiculoId)['usuario_id'] == usuarioId,
      orElse: () => throw const _ErrorDemo(
        404,
        'NO_ENCONTRADO',
        'No se encontró la sesión de parqueo.',
      ),
    );
  }

  String _estadoFiscal(_Sesion? s) {
    if (s == null || !s.activa) {
      return 'SIN_SESION';
    }
    final DateTime ahora = _ahora;
    if (ahora.isBefore(s.vence)) {
      return 'ACTIVO';
    }
    if (ahora.isBefore(s.vence.add(const Duration(minutes: 15)))) {
      return 'EN_GRACIA';
    }
    return 'VENCIDO';
  }

  Map<String, dynamic> _sesionJson(_Sesion s) {
    final DateTime referencia = s.fin ?? _ahora;
    final int transcurridos = math.max(
      0,
      referencia.difference(s.inicio).inMinutes,
    );
    final int restantes = math.max(0, s.vence.difference(_ahora).inMinutes);
    return <String, dynamic>{
      'id': s.id,
      'vehiculo_id': s.vehiculoId,
      'placa': _vehiculo(s.vehiculoId)['placa'],
      'tramo_id': s.tramo.id,
      'tramo_nombre': s.tramo.nombre,
      'zona_codigo': s.tramo.zona,
      'estado': s.activa ? 'ACTIVA' : 'FINALIZADA',
      'estado_fiscal': _estadoFiscal(s),
      'inicio_en': _iso(s.inicio),
      'vence_en': _iso(s.vence),
      'fin_en': s.fin == null ? null : _iso(s.fin!),
      'minutos_transcurridos': transcurridos,
      'minutos_restantes': s.activa ? restantes : 0,
      'tarifa_hora_centavos': s.tarifaHora,
      'tarifa_bloque_centavos': s.tarifaBloque,
      'bloque_minutos': s.bloqueMinutos,
      'maximo_minutos': s.maximoMinutos,
      'monto_reservado_centavos': s.reservado,
      'monto_cobrado_centavos': s.cobrado,
      'reembolso_centavos': s.reembolso,
      'exoneracion': s.exoneracion,
    };
  }

  ({int estado, Object cuerpo}) _iniciarParqueo(RequestOptions o) {
    final String usuarioId = _usuario(o)['id'] as String;
    final Map<String, dynamic> cuerpo = _cuerpo(o);
    final Map<String, dynamic> vehiculo = _vehiculoPropio(
      o,
      '${cuerpo['vehiculo_id'] ?? ''}',
    );
    final String placa = vehiculo['placa'] as String;
    if (_stickerDe(vehiculo['id'] as String)?['estado'] != 'ACTIVO') {
      throw _ErrorDemo(
        422,
        'VEHICULO_SIN_NFC',
        'El vehículo $placa no tiene un sticker NFC activo.',
      );
    }
    if (_sesiones.any((s) => s.activa && s.vehiculoId == vehiculo['id'])) {
      throw _ErrorDemo(
        409,
        'SESION_ACTIVA_EXISTENTE',
        'El vehículo $placa ya tiene una sesión activa.',
      );
    }
    final double precision = (cuerpo['precision_m'] as num?)?.toDouble() ?? 0;
    if (precision > 15) {
      throw _ErrorDemo(
        422,
        'GPS_IMPRECISO',
        'La precisión del GPS es de ${precision.round()} m (máximo 15 m). '
            'Espera unos segundos e intenta de nuevo.',
        <String, dynamic>{'precision_m': precision.round()},
      );
    }
    final double latitud = (cuerpo['latitud'] as num).toDouble();
    final double longitud = (cuerpo['longitud'] as num).toDouble();
    _TramoDemo? tramo;
    double distancia = double.infinity;
    for (final _TramoDemo t in _tramos) {
      if (t.contiene(latitud, longitud)) {
        tramo = t;
        break;
      }
      distancia = math.min(distancia, t.distanciaM(latitud, longitud));
    }
    if (tramo == null) {
      throw _ErrorDemo(
        422,
        'FUERA_DE_GEOCERCA',
        'El vehículo está a ${distancia.round()} m del tramo más cercano '
            '(máximo 15 m).',
        <String, dynamic>{'distancia_m': distancia.round()},
      );
    }
    final _Sesion sesion = _nuevaSesion(
      vehiculoId: vehiculo['id'] as String,
      tramo: tramo,
      inicio: _ahora,
    );
    final int saldo = _saldos[usuarioId] ?? 0;
    if (saldo < sesion.reservado) {
      throw _ErrorDemo(
        422,
        'SALDO_INSUFICIENTE',
        'Se requieren ${sesion.reservado} centavos y el saldo es $saldo.',
        <String, dynamic>{
          'requerido_centavos': sesion.reservado,
          'saldo_centavos': saldo,
        },
      );
    }
    _sesiones.add(sesion);
    if (sesion.reservado > 0) {
      _registrarMovimiento(
        usuarioId,
        credito: false,
        monto: sesion.reservado,
        concepto: 'PARQUEO',
        referencia: 'Zona ${tramo.zona} · $placa',
      );
    }
    return (estado: 201, cuerpo: _sesionJson(sesion));
  }

  ({int estado, Object cuerpo}) _finalizar(RequestOptions o, String id) {
    final String usuarioId = _usuario(o)['id'] as String;
    final _Sesion sesion = _sesionPropia(o, id);
    if (!sesion.activa) {
      throw const _ErrorDemo(409, 'CONFLICTO', 'La sesión ya fue finalizada.');
    }
    final DateTime fin = _ahora;
    final int minutos = math.max(1, fin.difference(sesion.inicio).inMinutes);
    final int bloques = math.min(
      math.max(1, (minutos / sesion.bloqueMinutos).ceil()),
      sesion.maximoMinutos ~/ sesion.bloqueMinutos,
    );
    final int cobrado = math.min(
      sesion.reservado,
      costoFracciones(bloques, sesion.tarifaHora, sesion.bloqueMinutos),
    );
    sesion
      ..fin = fin
      ..cobrado = cobrado
      ..reembolso = sesion.reservado - cobrado;
    if (sesion.reembolso! > 0) {
      _registrarMovimiento(
        usuarioId,
        credito: true,
        monto: sesion.reembolso!,
        concepto: 'REEMBOLSO',
        referencia:
            'Zona ${sesion.tramo.zona} · ${_vehiculo(sesion.vehiculoId)['placa']}',
      );
    }
    return _ok(_sesionJson(sesion));
  }

  ({int estado, Object cuerpo}) _conIdempotencia(
    RequestOptions o,
    ({int estado, Object cuerpo}) Function() accion,
  ) {
    String? clave;
    o.headers.forEach((k, v) {
      if (k.toLowerCase() == 'idempotency-key') {
        clave = '$v';
      }
    });
    if (clave == null) {
      throw const _ErrorDemo(
        422,
        'VALIDACION_INVALIDA',
        'Falta el header Idempotency-Key.',
      );
    }
    final String huella = '${o.uri.path}|${jsonEncode(_cuerpo(o))}';
    final ({String huella, int estado, Object cuerpo})? previa =
        _idempotencia[clave];
    if (previa != null) {
      if (previa.huella != huella) {
        throw const _ErrorDemo(
          409,
          'IDEMPOTENCIA_CONFLICTO',
          'La Idempotency-Key ya se usó con un cuerpo distinto.',
        );
      }
      return (estado: previa.estado, cuerpo: previa.cuerpo);
    }
    final ({int estado, Object cuerpo}) respuesta = accion();
    _idempotencia[clave!] = (
      huella: huella,
      estado: respuesta.estado,
      cuerpo: respuesta.cuerpo,
    );
    return respuesta;
  }

  // ------------------------------------------------------ Fiscalización

  ({int minutos, int monto, bool cepo, bool grua}) _sancion(int excedidos) {
    // Ordenanza: 16–30 min $3; 31–60 $5 + cepo; 61–120 $10 + cepo;
    // más de 120 $40 + grúa.
    if (excedidos <= 30) {
      return (minutos: excedidos, monto: 300, cepo: false, grua: false);
    }
    if (excedidos <= 60) {
      return (minutos: excedidos, monto: 500, cepo: true, grua: false);
    }
    if (excedidos <= 120) {
      return (minutos: excedidos, monto: 1000, cepo: true, grua: false);
    }
    return (minutos: excedidos, monto: 4000, cepo: true, grua: true);
  }

  ({int estado, Object cuerpo}) _consultaFiscal(
    RequestOptions o,
    Map<String, String> consulta,
  ) {
    _controlador(o);
    final String? uid = consulta['nfc_uid'];
    final String? codigo = consulta['codigo_impreso'];
    final String? placa = consulta['placa']?.toUpperCase();
    Map<String, dynamic>? vehiculo;
    String metodo;
    if (uid != null) {
      metodo = 'NFC';
      final Map<String, dynamic>? sticker = _stickers
          .where((s) => s['uid'] == uid && s['estado'] == 'ACTIVO')
          .firstOrNull;
      vehiculo = sticker == null
          ? null
          : _vehiculo(sticker['vehiculo_id'] as String);
    } else if (codigo != null) {
      metodo = 'CODIGO';
      final Map<String, dynamic>? sticker = _stickers
          .where(
            (s) => s['codigo_impreso'] == codigo && s['estado'] == 'ACTIVO',
          )
          .firstOrNull;
      vehiculo = sticker == null
          ? null
          : _vehiculo(sticker['vehiculo_id'] as String);
    } else {
      metodo = 'PLACA';
      vehiculo = _vehiculos.where((v) => v['placa'] == placa).firstOrNull;
    }
    if (vehiculo == null) {
      throw _ErrorDemo(404, 'NO_ENCONTRADO', switch (metodo) {
        'NFC' => 'El sticker leído no está vinculado a ningún vehículo.',
        'CODIGO' => 'No se encontró un sticker activo con el código $codigo.',
        _ => 'No se encontró el vehículo con placa $placa.',
      });
    }
    _Sesion? sesion;
    for (final _Sesion s in _sesiones) {
      if (s.activa && s.vehiculoId == vehiculo['id']) {
        sesion = s;
      }
    }
    final String estado = _estadoFiscal(sesion);
    final int excedidos = sesion == null
        ? 0
        : math.max(0, _ahora.difference(sesion.vence).inMinutes);
    final bool yaSancionada =
        sesion != null &&
        _infracciones.any(
          (i) => i['sesion_id'] == sesion!.id && i['estado'] != 'ANULADA',
        );
    final ({int minutos, int monto, bool cepo, bool grua}) sancion = _sancion(
      excedidos,
    );
    _verificaciones.add(
      _verificacion(
        vehiculoId: vehiculo['id'] as String,
        placa: vehiculo['placa'] as String,
        metodo: metodo,
        estado: estado,
        tramo: sesion?.tramo.nombre,
      ),
    );
    return _ok(<String, dynamic>{
      'consultado_por': metodo,
      'vehiculo': _vehiculoJson(vehiculo),
      'sesion': sesion == null ? null : _sesionJson(sesion),
      'estado_fiscal': estado,
      'minutos_excedidos': estado == 'VENCIDO' ? excedidos : 0,
      'infraccion_sugerida': estado == 'VENCIDO' && !yaSancionada
          ? <String, dynamic>{
              'minutos_excedidos': sancion.minutos,
              'monto_centavos': sancion.monto,
              'cepo': sancion.cepo,
              'grua': sancion.grua,
            }
          : null,
      'consultado_en': _iso(_ahora),
    });
  }

  ({int estado, Object cuerpo}) _resumen(RequestOptions o) {
    _controlador(o);
    final Map<String, int> porEstado = Map<String, int>.of(_baseTurno);
    for (final Map<String, dynamic> v in _verificaciones) {
      final String estado = v['estado_fiscal'] as String;
      porEstado[estado] = (porEstado[estado] ?? 0) + 1;
    }
    final int total = porEstado.values.fold(0, (a, b) => a + b);
    return _ok(<String, dynamic>{
      'turno': <String, dynamic>{
        'id': 'cc000000-0000-4000-8000-00000000000c',
        'zona_codigo': 'A',
        'zona_nombre': 'Centro Histórico',
        'inicio_en': _iso(_inicioTurno),
        'fin_en': _iso(_inicioTurno.add(const Duration(hours: 4))),
      },
      'desde_en': _iso(_inicioTurno),
      'verificados': total,
      'por_estado': porEstado,
    });
  }

  ({int estado, Object cuerpo}) _registrarInfraccion(RequestOptions o) {
    final Map<String, dynamic> controlador = _controlador(o);
    final Map<String, dynamic> cuerpo = _cuerpo(o);
    final String motivo = '${cuerpo['motivo'] ?? 'EXCESO_TIEMPO'}';
    final String observacion = '${cuerpo['observacion'] ?? ''}'.trim();
    if (motivo == 'SIN_REGISTRO') {
      return _registrarSinRegistro(controlador, cuerpo, observacion);
    }
    final String sesionId = '${cuerpo['sesion_id'] ?? ''}';
    final _Sesion sesion = _sesiones.firstWhere(
      (s) => s.id == sesionId,
      orElse: () => throw const _ErrorDemo(
        404,
        'NO_ENCONTRADO',
        'No se encontró la sesión.',
      ),
    );
    final int excedidos = math.max(
      0,
      _ahora.difference(sesion.vence).inMinutes,
    );
    if (_estadoFiscal(sesion) != 'VENCIDO' || excedidos < 16) {
      throw const _ErrorDemo(
        422,
        'VALIDACION_INVALIDA',
        'Solo se registra una novedad con 16 minutos excedidos o más.',
      );
    }
    if (_infracciones.any(
      (i) => i['sesion_id'] == sesionId && i['estado'] != 'ANULADA',
    )) {
      throw const _ErrorDemo(
        409,
        'INFRACCION_DUPLICADA',
        'La sesión ya tiene una infracción registrada.',
      );
    }
    final ({int minutos, int monto, bool cepo, bool grua}) sancion = _sancion(
      excedidos,
    );
    final Map<String, dynamic> infraccion = _nuevaInfraccion(
      controladorId: controlador['id'] as String,
      motivo: 'EXCESO_TIEMPO',
      placa: _vehiculo(sesion.vehiculoId)['placa'] as String,
      vehiculoId: sesion.vehiculoId,
      sesionId: sesionId,
      minutos: sancion.minutos,
      monto: sancion.monto,
      cepo: sancion.cepo,
      grua: sancion.grua,
      observacion: observacion,
    );
    _infracciones.add(infraccion);
    return (estado: 201, cuerpo: _infraccionJson(infraccion));
  }

  /// Art. 6 y 19: boleta por no registrar la ocupación, aunque la placa no
  /// esté en la app.
  ({int estado, Object cuerpo}) _registrarSinRegistro(
    Map<String, dynamic> controlador,
    Map<String, dynamic> cuerpo,
    String observacion,
  ) {
    final String placa = '${cuerpo['placa'] ?? ''}'.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{3}-[0-9]{3,4}$').hasMatch(placa)) {
      throw const _ErrorDemo(
        422,
        'VALIDACION_INVALIDA',
        'La placa tiene el formato ABC-1234.',
      );
    }
    final Map<String, dynamic>? vehiculo = _vehiculos
        .where((v) => v['placa'] == placa)
        .firstOrNull;
    if (vehiculo != null) {
      if (_exoneracionVigente(vehiculo) == 'DISCAPACIDAD') {
        throw _ErrorDemo(
          422,
          'VEHICULO_EXONERADO',
          'El vehículo $placa tiene salvoconducto vigente.',
        );
      }
      if (_sesiones.any((s) => s.activa && s.vehiculoId == vehiculo['id'])) {
        throw const _ErrorDemo(
          422,
          'VALIDACION_INVALIDA',
          'El vehículo tiene una sesión activa: usa EXCESO_TIEMPO.',
        );
      }
    }
    final DateTime hoyLoja = _ahora.subtract(const Duration(hours: 5));
    final DateTime inicioDia = DateTime.utc(
      hoyLoja.year,
      hoyLoja.month,
      hoyLoja.day,
    ).add(const Duration(hours: 5));
    if (_infracciones.any(
      (i) =>
          i['placa'] == placa &&
          i['motivo'] == 'SIN_REGISTRO' &&
          i['estado'] != 'ANULADA' &&
          !DateTime.parse(i['creada_en'] as String).isBefore(inicioDia),
    )) {
      throw const _ErrorDemo(
        409,
        'INFRACCION_DUPLICADA',
        'La placa ya tiene una boleta por no registrar la ocupación hoy.',
      );
    }
    final Map<String, dynamic> infraccion = _nuevaInfraccion(
      controladorId: controlador['id'] as String,
      motivo: 'SIN_REGISTRO',
      placa: placa,
      vehiculoId: vehiculo?['id'] as String?,
      minutos: 0,
      monto: 300,
      cepo: false,
      grua: false,
      observacion: observacion,
    );
    _infracciones.add(infraccion);
    return (estado: 201, cuerpo: _infraccionJson(infraccion));
  }

  Map<String, dynamic> _nuevaInfraccion({
    required String controladorId,
    required String motivo,
    required String placa,
    required int minutos,
    required int monto,
    required bool cepo,
    required bool grua,
    String? vehiculoId,
    String? sesionId,
    String? observacion,
    DateTime? creada,
  }) {
    final DateTime fecha = creada ?? _ahora;
    _numeroBoleta += 1;
    return <String, dynamic>{
      'id': _uuid.v4(),
      'numero_boleta': _numeroBoleta,
      'motivo': motivo,
      'sesion_id': sesionId,
      'vehiculo_id': vehiculoId,
      'placa': placa,
      'controlador_id': controladorId,
      'minutos_excedidos': minutos,
      'monto_centavos': monto,
      'cepo': cepo,
      'grua': grua,
      'estado': 'REGISTRADA',
      'observacion': (observacion?.isEmpty ?? true) ? null : observacion,
      'evidencias': <String>[],
      'vence_plazo_en': _iso(finDePlazo(fecha)),
      'pagada_en': null,
      'motivo_estado': null,
      'creada_en': _iso(fecha),
    };
  }

  /// Art. 15-16: 10 días hábiles (lunes a viernes, hora de Loja) desde el día
  /// siguiente a la notificación; vence al terminar el décimo.
  static DateTime finDePlazo(DateTime notificada) {
    final DateTime local = notificada.toUtc().subtract(
      const Duration(hours: 5),
    );
    DateTime dia = DateTime.utc(local.year, local.month, local.day);
    int contados = 0;
    while (contados < 10) {
      dia = dia.add(const Duration(days: 1));
      if (dia.weekday <= DateTime.friday) {
        contados += 1;
      }
    }
    return dia.add(const Duration(days: 1, hours: 5));
  }

  /// Respuesta `Infraccion`; `publica` oculta fotos y observación (Art. 11).
  Map<String, dynamic> _infraccionJson(
    Map<String, dynamic> i, {
    bool publica = false,
  }) {
    final List<String> tipos = (i['evidencias'] as List<dynamic>)
        .cast<String>();
    final String estado = i['estado'] as String;
    final DateTime vence = DateTime.parse(i['vence_plazo_en'] as String);
    final String id = i['id'] as String;
    return <String, dynamic>{
      ...i,
      'observacion': publica ? null : i['observacion'],
      'evidencia_url': !publica && tipos.contains('INCUMPLIMIENTO')
          ? '$urlBase/evidencias/$id'
          : null,
      'evidencias': publica
          ? <Map<String, dynamic>>[]
          : <Map<String, dynamic>>[
              for (final String tipo in tipos)
                <String, dynamic>{
                  'tipo': tipo,
                  'url': '$urlBase/evidencias/$id?tipo=$tipo',
                  'creada_en': i['creada_en'],
                },
            ],
      'evidencia_completa': <String>[
        'INCUMPLIMIENTO',
        'VEHICULO',
        'BOLETA_FIJADA',
      ].every(tipos.contains),
      'plazo_vigente':
          (estado == 'REGISTRADA' || estado == 'IMPUGNADA') &&
          _ahora.isBefore(vence),
    };
  }

  ({int estado, Object cuerpo}) _adjuntarEvidencia(
    RequestOptions o,
    String id,
  ) {
    final Map<String, dynamic> controlador = _controlador(o);
    final Map<String, dynamic> infraccion = _infracciones.firstWhere(
      (i) => i['id'] == id,
      orElse: () => throw const _ErrorDemo(
        404,
        'NO_ENCONTRADO',
        'No se encontró la infracción.',
      ),
    );
    if (infraccion['controlador_id'] != controlador['id']) {
      throw const _ErrorDemo(
        403,
        'SIN_PERMISO',
        'Solo el controlador que la registró puede adjuntar la foto.',
      );
    }
    String tipo = 'INCUMPLIMIENTO';
    final Object? datos = o.data;
    if (datos is FormData) {
      for (final MapEntry<String, String> campo in datos.fields) {
        if (campo.key == 'tipo') {
          tipo = campo.value;
        }
      }
    }
    final List<String> tipos = (infraccion['evidencias'] as List<dynamic>)
        .cast<String>();
    if (infraccion['estado'] != 'REGISTRADA' || tipos.contains(tipo)) {
      throw const _ErrorDemo(
        409,
        'CONFLICTO',
        'La infracción ya tiene esa foto o no está registrada.',
      );
    }
    infraccion['evidencias'] = <String>[...tipos, tipo];
    return _ok(_infraccionJson(infraccion));
  }

  ({int estado, Object cuerpo}) _infraccionesPorPlaca(
    RequestOptions o,
    Map<String, String> consulta,
  ) {
    final Map<String, dynamic> usuario = _usuario(o);
    final String placa = (consulta['placa'] ?? '').trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{3}-[0-9]{3,4}$').hasMatch(placa)) {
      throw const _ErrorDemo(
        422,
        'VALIDACION_INVALIDA',
        'La placa tiene el formato ABC-1234.',
      );
    }
    final List<Map<String, dynamic>> filas = <Map<String, dynamic>>[
      for (final Map<String, dynamic> i in _infracciones.reversed)
        if (i['placa'] == placa)
          _infraccionJson(
            i,
            publica:
                usuario['rol'] == 'CONDUCTOR' &&
                (i['vehiculo_id'] == null ||
                    _vehiculo(i['vehiculo_id'] as String)['usuario_id'] !=
                        usuario['id']),
          ),
    ];
    return _ok(_pagina(filas, consulta));
  }

  /// Art. 16: pago voluntario con el saldo dentro del plazo.
  ({int estado, Object cuerpo}) _pagarInfraccion(RequestOptions o, String id) {
    final String usuarioId = _usuario(o)['id'] as String;
    final Map<String, dynamic> infraccion = _infracciones.firstWhere(
      (i) => i['id'] == id,
      orElse: () => throw const _ErrorDemo(
        404,
        'NO_ENCONTRADO',
        'No se encontró la infracción.',
      ),
    );
    final String? vehiculoId = infraccion['vehiculo_id'] as String?;
    if (vehiculoId == null ||
        _vehiculo(vehiculoId)['usuario_id'] != usuarioId) {
      throw const _ErrorDemo(
        403,
        'SIN_PERMISO',
        'Solo el propietario del vehículo puede pagar la multa.',
      );
    }
    final String estado = infraccion['estado'] as String;
    if (estado != 'REGISTRADA' && estado != 'IMPUGNADA') {
      throw _ErrorDemo(
        409,
        'INFRACCION_NO_PAGABLE',
        'La infracción está $estado y ya no se paga en la app.',
      );
    }
    final DateTime vence = DateTime.parse(
      infraccion['vence_plazo_en'] as String,
    );
    if (estado == 'REGISTRADA' && !_ahora.isBefore(vence)) {
      throw const _ErrorDemo(
        422,
        'PLAZO_VENCIDO',
        'Pasó el plazo de 10 días hábiles para el pago voluntario.',
      );
    }
    final int monto = infraccion['monto_centavos'] as int;
    final int saldo = _saldos[usuarioId] ?? 0;
    if (saldo < monto) {
      throw _ErrorDemo(
        422,
        'SALDO_INSUFICIENTE',
        'Se requieren $monto centavos y el saldo es $saldo.',
        <String, dynamic>{'requerido_centavos': monto, 'saldo_centavos': saldo},
      );
    }
    _registrarMovimiento(
      usuarioId,
      credito: false,
      monto: monto,
      concepto: 'MULTA',
      referencia: 'Boleta ${infraccion['numero_boleta']}',
    );
    infraccion
      ..['estado'] = 'PAGADA'
      ..['pagada_en'] = _iso(_ahora);
    return _ok(_infraccionJson(infraccion));
  }

  // ------------------------------------------------------------ Utilidades

  static ({int estado, Object cuerpo}) _ok(Object cuerpo) =>
      (estado: 200, cuerpo: cuerpo);

  static String _iso(DateTime fecha) => fecha.toUtc().toIso8601String();

  static Map<String, dynamic> _cuerpo(RequestOptions o) {
    final Object? datos = o.data;
    if (datos is Map) {
      return datos.cast<String, dynamic>();
    }
    if (datos is String && datos.isNotEmpty) {
      final Object? decodificado = jsonDecode(datos);
      if (decodificado is Map) {
        return decodificado.cast<String, dynamic>();
      }
    }
    return <String, dynamic>{};
  }

  static Map<String, dynamic> _pagina(
    List<Map<String, dynamic>> lista,
    Map<String, String> consulta,
  ) {
    final int limite = int.tryParse(consulta['limite'] ?? '') ?? 20;
    final int desde = int.tryParse(consulta['cursor'] ?? '') ?? 0;
    final int hasta = math.min(lista.length, desde + limite);
    return <String, dynamic>{
      'items': desde >= lista.length
          ? <Map<String, dynamic>>[]
          : lista.sublist(desde, hasta),
      'siguiente_cursor': hasta < lista.length ? '$hasta' : null,
    };
  }
}

/// Sesión de parqueo en memoria.
class _Sesion {
  _Sesion({
    required this.id,
    required this.vehiculoId,
    required this.tramo,
    required this.inicio,
    required this.vence,
    required this.maximoMinutos,
    required this.bloqueMinutos,
    required this.tarifaBloque,
    required this.tarifaHora,
    required this.reservado,
    this.exoneracion = 'NINGUNA',
  });

  final String id;
  final String vehiculoId;
  final _TramoDemo tramo;
  final DateTime inicio;
  final DateTime vence;
  final int maximoMinutos;
  final int bloqueMinutos;
  final int tarifaBloque;
  final int tarifaHora;
  final int reservado;
  final String exoneracion;
  DateTime? fin;
  int? cobrado;
  int? reembolso;

  bool get activa => fin == null;
}

/// Tramo rectangular (la geocerca ya incluye el margen de 15 m).
class _TramoDemo {
  const _TramoDemo({
    required this.id,
    required this.zona,
    required this.nombre,
    required this.desde,
    required this.hasta,
    required this.cajones,
    required this.oeste,
    required this.este,
    required this.sur,
    required this.norte,
  });

  final String id;
  final String zona;
  final String nombre;
  final String desde;
  final String hasta;
  final int cajones;
  final double oeste;
  final double este;
  final double sur;
  final double norte;

  static const double _mPorGradoLat = 110574;
  static const double _mPorGradoLon = 111050; // cos(-4°) × 111 320

  bool contiene(double latitud, double longitud) =>
      latitud >= sur &&
      latitud <= norte &&
      longitud >= oeste &&
      longitud <= este;

  /// Distancia aproximada en metros al borde del rectángulo.
  double distanciaM(double latitud, double longitud) {
    final double dLat = latitud < sur
        ? sur - latitud
        : latitud > norte
        ? latitud - norte
        : 0;
    final double dLon = longitud < oeste
        ? oeste - longitud
        : longitud > este
        ? longitud - este
        : 0;
    final double x = dLon * _mPorGradoLon;
    final double y = dLat * _mPorGradoLat;
    return math.sqrt(x * x + y * y);
  }

  Map<String, dynamic> aJson() {
    final double alto = (norte - sur) * _mPorGradoLat;
    final double ancho = (este - oeste) * _mPorGradoLon;
    final bool vertical = alto >= ancho;
    final double centroLon = (oeste + este) / 2;
    final double centroLat = (sur + norte) / 2;
    return <String, dynamic>{
      'id': id,
      'zona_codigo': zona,
      'nombre': nombre,
      'desde_calle': desde,
      'hasta_calle': hasta,
      'capacidad_cajones': cajones,
      'longitud_m': (vertical ? alto : ancho).roundToDouble(),
      'geom': <String, dynamic>{
        'type': 'LineString',
        'coordinates': vertical
            ? <List<double>>[
                <double>[centroLon, sur],
                <double>[centroLon, norte],
              ]
            : <List<double>>[
                <double>[oeste, centroLat],
                <double>[este, centroLat],
              ],
      },
      'geocerca': <String, dynamic>{
        'type': 'Polygon',
        'coordinates': <List<List<double>>>[
          <List<double>>[
            <double>[oeste, sur],
            <double>[este, sur],
            <double>[este, norte],
            <double>[oeste, norte],
            <double>[oeste, sur],
          ],
        ],
      },
    };
  }
}

/// Error con el sobre de CONVENCIONES §6.
class _ErrorDemo implements Exception {
  const _ErrorDemo(
    this.estado,
    this.codigo,
    this.mensaje, [
    this.detalle = const <String, dynamic>{},
  ]);

  final int estado;
  final String codigo;
  final String mensaje;
  final Map<String, dynamic> detalle;

  Map<String, dynamic> sobre() => <String, dynamic>{
    'error': <String, dynamic>{
      'codigo': codigo,
      'mensaje': mensaje,
      'detalle': detalle,
      'trace_id':
          'demo${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}',
    },
  };
}
