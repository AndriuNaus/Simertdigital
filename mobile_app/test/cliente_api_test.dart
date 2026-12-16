import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nfc_manager/ndef_record.dart';
import 'package:simert_movil/datos/api/error_api.dart';
import 'package:simert_movil/datos/api/simert_api.dart';
import 'package:simert_movil/modelos/catalogo.dart';
import 'package:simert_movil/modelos/estado_simert.dart';
import 'package:simert_movil/modelos/fiscalizacion.dart';
import 'package:simert_movil/modelos/parqueo.dart';
import 'package:simert_movil/modelos/usuario.dart';
import 'package:simert_movil/servicios/lector_nfc.dart';

import 'apoyo/api_falsa.dart';
import 'apoyo/datos_prueba.dart';

void main() {
  group('Modelos espejo del contrato v1.1.0', () {
    test('SesionParqueo lee montos en centavos y fechas en UTC', () {
      final SesionParqueo sesion = SesionParqueo.desdeJson(sesionParqueoJson());
      expect(sesion.montoReservadoCentavos, 100);
      expect(sesion.tarifaBloqueCentavos, 25);
      expect(sesion.estadoFiscal, EstadoSimert.activo);
      expect(sesion.venceEn.isUtc, isTrue);
    });

    test('ConsultaFiscal VENCIDO trae la infracción sugerida', () {
      final ConsultaFiscal consulta = ConsultaFiscal.desdeJson(
        consultaFiscalJson(),
      );
      expect(consulta.estadoFiscal, EstadoSimert.vencido);
      expect(consulta.consultadoPor, MetodoConsulta.placa);
      expect(consulta.infraccionSugerida!.montoCentavos, 500);
      expect(consulta.infraccionSugerida!.cepo, isTrue);
      expect(consulta.vehiculo.nfc!.codigoImpreso, 'LJ-7F3K-92QD');
    });

    test('Zona calcula la reserva máxima (A: 100 ¢, B: 75 ¢)', () {
      final List<Zona> zonas = zonasJson.map(Zona.desdeJson).toList();
      expect(zonas[0].reservaMaximaCentavos, 100);
      expect(zonas[1].reservaMaximaCentavos, 75);
    });

    test('Tramo.contiene usa el anillo GeoJSON [longitud, latitud]', () {
      final Tramo tramo = Tramo.desdeJson(tramoJson);
      expect(tramo.contiene(-3.995012, -79.204318), isTrue);
      expect(tramo.contiene(-3.990000, -79.200000), isFalse);
    });

    test('ResumenFiscalizacion cuenta por estado fiscal', () {
      final ResumenFiscalizacion resumen = ResumenFiscalizacion.desdeJson(
        resumenJson,
      );
      expect(resumen.verificados, 38);
      expect(resumen.porEstado[EstadoSimert.vencido], 5);
      expect(resumen.turno!.zonaCodigo, 'A');
    });
  });

  group('SimertApi', () {
    test('agrega el Bearer y renueva el token una vez ante un 401', () async {
      int llamadas = 0;
      final ApiFalsa falsa = ApiFalsa(<String, Manejador>{
        'POST /auth/login': responder(sesionAuthJson()),
        'POST /auth/refresh': responder(<String, dynamic>{
          ...sesionAuthJson(),
          'access_token': 'acceso-2',
        }),
        'GET /billetera': (p) {
          llamadas++;
          return p.cabeceras['Authorization'] == 'Bearer acceso-2'
              ? RespuestaFalsa(200, billeteraJson())
              : RespuestaFalsa.error(401, 'NO_AUTENTICADO', 'Token vencido');
        },
      });
      SesionAuth? renovada;
      final SimertApi api = SimertApi(falsa.crearDio())
        ..alCambiarSesion = (s) => renovada = s;

      await api.iniciarSesion(
        identificacion: '1104567890',
        contrasena: 'x' * 8,
      );
      final billetera = await api.obtenerBilletera();

      expect(billetera.saldoCentavos, 460);
      expect(llamadas, 2);
      expect(renovada?.accessToken, 'acceso-2');
      expect(falsa.de('POST /auth/refresh').single.json, <String, dynamic>{
        'refresh_token': 'refresco-1',
      });
    });

    test('POST /parqueos envía Idempotency-Key y no envía duración', () async {
      final ApiFalsa falsa = ApiFalsa(<String, Manejador>{
        'POST /parqueos': responder(sesionParqueoJson(), estado: 201),
      });
      final SimertApi api = SimertApi(falsa.crearDio());

      await api.iniciarParqueo(
        const SesionCrear(
          vehiculoId: idVehiculo,
          latitud: -3.995012,
          longitud: -79.204318,
          precisionM: 6,
        ),
        claveIdempotencia: 'clave-1',
      );

      final PeticionRegistrada peticion = falsa.de('POST /parqueos').single;
      expect(peticion.cabeceras['Idempotency-Key'], 'clave-1');
      expect(peticion.json.keys, <String>[
        'vehiculo_id',
        'latitud',
        'longitud',
        'precision_m',
      ]);
    });

    test('consulta fiscal manda exactamente un parámetro', () async {
      final ApiFalsa falsa = ApiFalsa(<String, Manejador>{
        'GET /fiscalizacion/consulta': responder(consultaFiscalJson()),
      });
      await SimertApi(falsa.crearDio()).consultarVehiculo(placa: 'PBX-1234');
      expect(falsa.peticiones.single.consulta, <String, String>{
        'placa': 'PBX-1234',
      });
    });

    test('traduce el sobre de error y la falta de red', () async {
      final ApiFalsa falsa = ApiFalsa(<String, Manejador>{
        'POST /parqueos': (_) => RespuestaFalsa.error(
          422,
          'FUERA_DE_GEOCERCA',
          'El vehículo está a 42 m del tramo más cercano (máximo 15 m).',
          detalle: <String, dynamic>{'distancia_m': 42},
        ),
        'GET /zonas': (_) => const RespuestaFalsa.sinConexion(),
      });
      final SimertApi api = SimertApi(falsa.crearDio());

      await expectLater(
        api.iniciarParqueo(
          const SesionCrear(vehiculoId: idVehiculo, latitud: -4, longitud: -79),
          claveIdempotencia: 'k',
        ),
        throwsA(
          isA<ErrorApi>()
              .having((e) => e.codigo, 'codigo', 'FUERA_DE_GEOCERCA')
              .having((e) => e.detalle['distancia_m'], 'distancia', 42)
              .having((e) => e.traceId, 'trace', '5d1c8a0f2b6e4c77'),
        ),
      );
      await expectLater(
        api.listarZonas(),
        throwsA(
          isA<ErrorApi>()
              .having((e) => e.sinConexion, 'sinConexion', isTrue)
              .having((e) => e.codigo, 'codigo', isNull),
        ),
      );
    });

    test('la evidencia viaja como multipart con su tipo y la foto', () async {
      final ApiFalsa falsa = ApiFalsa(<String, Manejador>{
        'POST /fiscalizacion/infracciones/abc/evidencia': responder(
          infraccionJson(fotos: <String>['VEHICULO']),
        ),
      });
      final Infraccion infraccion = await SimertApi(falsa.crearDio())
          .adjuntarEvidencia(
            infraccionId: 'abc',
            bytes: Uint8List.fromList(<int>[1, 2, 3]),
            nombreArchivo: 'foto.jpg',
            tipo: TipoEvidencia.vehiculo,
          );
      expect(infraccion.tiposConFoto, <TipoEvidencia>{TipoEvidencia.vehiculo});
      expect(infraccion.evidenciaCompleta, isFalse);
      expect(falsa.peticiones.single.json, <String, dynamic>{
        'tipo': 'VEHICULO',
        'foto': 'foto.jpg',
      });
    });

    test('la boleta por no registro viaja solo con la placa', () async {
      final ApiFalsa falsa = ApiFalsa(<String, Manejador>{
        'POST /fiscalizacion/infracciones': responder(
          infraccionJson(motivo: 'SIN_REGISTRO', monto: 300),
          estado: 201,
        ),
      });
      final Infraccion infraccion = await SimertApi(falsa.crearDio())
          .registrarInfraccion(
            motivo: MotivoInfraccion.sinRegistro,
            placa: 'PBX-1234',
          );
      expect(falsa.peticiones.single.json, <String, dynamic>{
        'motivo': 'SIN_REGISTRO',
        'placa': 'PBX-1234',
      });
      expect(infraccion.motivo, MotivoInfraccion.sinRegistro);
      expect(infraccion.sesionId, isNull);
      expect(infraccion.numeroVisible, 'B-000123');
    });

    test('el pago de una boleta lleva Idempotency-Key', () async {
      final ApiFalsa falsa = ApiFalsa(<String, Manejador>{
        'POST /infracciones/abc/pago': responder(
          infraccionJson(id: 'abc', estado: 'PAGADA'),
        ),
      });
      final Infraccion pagada = await SimertApi(falsa.crearDio())
          .pagarInfraccion('abc', claveIdempotencia: 'clave-1');
      expect(pagada.estado, EstadoInfraccion.pagada);
      expect(pagada.pagable, isFalse);
      expect(falsa.peticiones.single.cabeceras['Idempotency-Key'], 'clave-1');
    });
  });

  group('Tarifas por fracciones (Res. 33-A-2025, Art. 12)', () {
    test('Zona A: 15 min por fracción, 8 fracciones = \$1.00', () {
      final Zona a = Zona.desdeJson(zonasJson.first);
      expect(
        <int>[for (int n = 1; n <= 8; n++) a.costoFracciones(n)],
        <int>[13, 25, 38, 50, 63, 75, 88, 100],
      );
      expect(a.reservaMaximaCentavos, 100);
    });

    test('Zona B: 30 min por fracción, 6 fracciones = \$0.75', () {
      final Zona b = Zona.desdeJson(zonasJson.last);
      expect(b.costoFracciones(1), 13);
      expect(b.reservaMaximaCentavos, 75);
    });
  });

  group('Lectura NFC', () {
    test('extrae el código impreso de un registro NDEF de texto', () {
      final List<int> texto = utf8.encode('LJ-7F3K-92QD');
      final NdefMessage mensaje = NdefMessage(
        records: <NdefRecord>[
          NdefRecord(
            typeNameFormat: TypeNameFormat.wellKnown,
            type: Uint8List.fromList(<int>[0x54]),
            identifier: Uint8List(0),
            payload: Uint8List.fromList(<int>[
              2,
              ...utf8.encode('es'),
              ...texto,
            ]),
          ),
        ],
      );
      expect(codigoImpresoDesdeNdef(mensaje), 'LJ-7F3K-92QD');
      expect(codigoImpresoDesdeNdef(null), isNull);
    });

    test('formatea el UID en hexadecimal con dos puntos', () {
      expect(uidHex(Uint8List.fromList(<int>[0x04, 0xA2, 0x7B])), '04:A2:7B');
    });
  });
}
