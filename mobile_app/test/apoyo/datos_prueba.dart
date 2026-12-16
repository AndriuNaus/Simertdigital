/// Cuerpos JSON tomados de los ejemplos de `docs/openapi.yaml` v1.1.0.
library;

const String idVehiculo = '6f1c2b8e-4a51-4c3f-9a1e-0f2d7c9b1a33';
const String idSesion = '1b7d0c44-1a2e-4f2b-9c11-77a1f0c2b901';

Map<String, dynamic> usuarioJson({String rol = 'CONDUCTOR'}) =>
    <String, dynamic>{
      'id': '0a8f3c5e-1111-4c3f-9a1e-0f2d7c9b1a33',
      'identificacion': '1104567890',
      'nombres': rol == 'CONDUCTOR' ? 'María José' : 'Carlos',
      'apellidos': rol == 'CONDUCTOR' ? 'Jaramillo' : 'Toledo',
      'email': 'maria.jaramillo@example.com',
      'rol': rol,
      'activo': true,
      'creado_en': '2026-11-20T14:05:00Z',
    };

Map<String, dynamic> sesionAuthJson({String rol = 'CONDUCTOR'}) =>
    <String, dynamic>{
      'access_token': 'acceso-1',
      'refresh_token': 'refresco-1',
      'token_type': 'Bearer',
      'expira_en': '2099-12-03T14:20:00Z',
      'usuario': usuarioJson(rol: rol),
    };

Map<String, dynamic> nfcJson({String estado = 'ACTIVO'}) => <String, dynamic>{
  'vehiculo_id': idVehiculo,
  'uid': '04:A2:7B:9C:11:60:80',
  'codigo_impreso': 'LJ-7F3K-92QD',
  'estado': estado,
  'vinculado_en': '2026-11-21T14:05:00Z',
  'revocado_en': null,
  'motivo_revocacion': null,
};

Map<String, dynamic> vehiculoJson({
  String id = idVehiculo,
  String placa = 'PBX-1234',
  bool conNfc = true,
  Map<String, dynamic>? exoneracion,
}) => <String, dynamic>{
  'id': id,
  'placa': placa,
  'marca': 'Toyota',
  'modelo': 'Corolla',
  'anio': 2021,
  'color': 'Blanco perla',
  'nfc': conNfc ? nfcJson() : null,
  'exoneracion': exoneracion,
  'creado_en': '2026-11-21T14:00:00Z',
};

/// Salvoconducto por discapacidad vigente (Res. 33-A-2025, Art. 8).
const Map<String, dynamic> exoneracionDiscapacidadJson = <String, dynamic>{
  'tipo': 'DISCAPACIDAD',
  'vigente': true,
  'salvoconducto_codigo': 'DMTT-2026-0042',
  'beneficiario': 'Jorge Ramírez',
  'vigente_hasta': '2027-06-30',
};

Map<String, dynamic> billeteraJson({int saldo = 460}) => <String, dynamic>{
  'usuario_id': '0a8f3c5e-1111-4c3f-9a1e-0f2d7c9b1a33',
  'saldo_centavos': saldo,
  'actualizado_en': '2026-12-03T14:05:00Z',
  'ultimos_movimientos': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': '9a000000-0000-4000-8000-000000000001',
      'tipo': 'DEBITO',
      'monto_centavos': 50,
      'saldo_resultante_centavos': 460,
      'concepto': 'PARQUEO',
      'referencia': null,
      'creado_en': '2026-12-03T13:05:00Z',
    },
    <String, dynamic>{
      'id': '9a000000-0000-4000-8000-000000000002',
      'tipo': 'CREDITO',
      'monto_centavos': 500,
      'saldo_resultante_centavos': 510,
      'concepto': 'RECARGA',
      'referencia': 'SIM-4F7K',
      'creado_en': '2026-12-02T15:00:00Z',
    },
  ],
};

Map<String, dynamic> sesionParqueoJson({
  String estadoFiscal = 'ACTIVO',
  DateTime? venceEn,
}) {
  final DateTime vence =
      venceEn ?? DateTime.now().toUtc().add(const Duration(minutes: 42));
  return <String, dynamic>{
    'id': idSesion,
    'vehiculo_id': idVehiculo,
    'placa': 'PBX-1234',
    'tramo_id': '7c000000-0000-4000-8000-000000000004',
    'tramo_nombre': 'Tramo 04 — 18 de Noviembre (Ramón Pinto a Sucre)',
    'zona_codigo': 'A',
    'estado': 'ACTIVA',
    'estado_fiscal': estadoFiscal,
    'inicio_en': vence.subtract(const Duration(minutes: 120)).toIso8601String(),
    'vence_en': vence.toIso8601String(),
    'fin_en': null,
    'minutos_transcurridos': 78,
    'minutos_restantes': 42,
    'tarifa_bloque_centavos': 25,
    'bloque_minutos': 30,
    'maximo_minutos': 120,
    'monto_reservado_centavos': 100,
    'monto_cobrado_centavos': null,
    'reembolso_centavos': null,
  };
}

const List<Map<String, dynamic>> zonasJson = <Map<String, dynamic>>[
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
];

/// Tramo cuya geocerca contiene (-3.995012, -79.204318).
const Map<String, dynamic> tramoJson = <String, dynamic>{
  'id': '7c000000-0000-4000-8000-000000000004',
  'zona_codigo': 'A',
  'nombre': 'Tramo 04 — 18 de Noviembre (Ramón Pinto a Sucre)',
  'desde_calle': 'Ramón Pinto',
  'hasta_calle': 'Sucre',
  'capacidad_cajones': 24,
  'longitud_m': 110.5,
  'geom': <String, dynamic>{
    'type': 'LineString',
    'coordinates': <List<double>>[
      <double>[-79.204318, -3.995012],
      <double>[-79.204201, -3.994871],
    ],
  },
  'geocerca': <String, dynamic>{
    'type': 'Polygon',
    'coordinates': <List<List<double>>>[
      <List<double>>[
        <double>[-79.2045, -3.9952],
        <double>[-79.2040, -3.9952],
        <double>[-79.2040, -3.9947],
        <double>[-79.2045, -3.9947],
        <double>[-79.2045, -3.9952],
      ],
    ],
  },
};

Map<String, dynamic> consultaFiscalJson({
  String estado = 'VENCIDO',
  String metodo = 'PLACA',
}) {
  final DateTime ahora = DateTime.now().toUtc();
  final bool conSesion = estado != 'SIN_SESION';
  return <String, dynamic>{
    'consultado_por': metodo,
    'vehiculo': vehiculoJson(),
    'sesion': conSesion
        ? sesionParqueoJson(
            estadoFiscal: estado,
            venceEn: estado == 'VENCIDO'
                ? ahora.subtract(const Duration(minutes: 38))
                : ahora.add(const Duration(minutes: 42)),
          )
        : null,
    'estado_fiscal': estado,
    'minutos_excedidos': estado == 'VENCIDO' ? 38 : 0,
    'infraccion_sugerida': estado == 'VENCIDO'
        ? <String, dynamic>{
            'minutos_excedidos': 38,
            'monto_centavos': 500,
            'cepo': true,
            'grua': false,
          }
        : null,
    'consultado_en': ahora.toIso8601String(),
  };
}

const Map<String, dynamic> resumenJson = <String, dynamic>{
  'turno': <String, dynamic>{
    'id': 'cc000000-0000-4000-8000-00000000000c',
    'zona_codigo': 'A',
    'zona_nombre': 'Centro Histórico',
    'inicio_en': '2026-12-03T19:00:00Z',
    'fin_en': '2026-12-03T23:00:00Z',
  },
  'desde_en': '2026-12-03T19:00:00Z',
  'verificados': 38,
  'por_estado': <String, int>{
    'ACTIVO': 29,
    'EN_GRACIA': 2,
    'VENCIDO': 5,
    'SIN_SESION': 2,
  },
};

const Map<String, dynamic> verificacionesJson = <String, dynamic>{
  'items': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'dd000000-0000-4000-8000-00000000000d',
      'vehiculo_id': idVehiculo,
      'placa': 'LBC-1234',
      'metodo': 'NFC',
      'estado_fiscal': 'ACTIVO',
      'tramo_nombre': 'Bolívar y Rocafuerte',
      'creada_en': '2026-12-03T21:01:00Z',
    },
  ],
  'siguiente_cursor': null,
};

const String idInfraccion = 'ee000000-0000-4000-8000-00000000000e';

/// Boleta v1.3.0: [fotos] son los tipos de evidencia ya subidos.
Map<String, dynamic> infraccionJson({
  String id = idInfraccion,
  String motivo = 'EXCESO_TIEMPO',
  String estado = 'REGISTRADA',
  int numero = 123,
  int monto = 500,
  bool plazoVigente = true,
  List<String> fotos = const <String>[],
}) => <String, dynamic>{
  'id': id,
  'numero_boleta': numero,
  'motivo': motivo,
  'sesion_id': motivo == 'EXCESO_TIEMPO' ? idSesion : null,
  'vehiculo_id': idVehiculo,
  'placa': 'PBX-1234',
  'controlador_id': '0a8f3c5e-1111-4c3f-9a1e-0f2d7c9b1a33',
  'minutos_excedidos': motivo == 'EXCESO_TIEMPO' ? 38 : 0,
  'monto_centavos': monto,
  'cepo': motivo == 'EXCESO_TIEMPO',
  'grua': false,
  'estado': estado,
  'observacion': 'Vehículo frente al local 12-34.',
  'evidencia_url': fotos.contains('INCUMPLIMIENTO')
      ? 'https://firmada/INCUMPLIMIENTO.jpg'
      : null,
  'evidencias': <Map<String, dynamic>>[
    for (final String tipo in fotos)
      <String, dynamic>{
        'tipo': tipo,
        'url': 'https://firmada/$tipo.jpg',
        'creada_en': '2026-12-03T21:11:00Z',
      },
  ],
  'evidencia_completa': fotos.length == 3,
  'vence_plazo_en': '2026-12-17T04:59:59Z',
  'plazo_vigente': plazoVigente,
  'pagada_en': estado == 'PAGADA' ? '2026-12-04T15:00:00Z' : null,
  'motivo_estado': null,
  'creada_en': '2026-12-03T21:10:00Z',
};
