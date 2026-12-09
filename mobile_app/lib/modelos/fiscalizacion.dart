import 'estado_simert.dart';
import 'json.dart';
import 'parqueo.dart';
import 'vehiculo.dart';

/// `MetodoConsulta`: cómo encontró el controlador el vehículo.
enum MetodoConsulta {
  nfc('NFC'),
  codigo('CODIGO'),
  placa('PLACA');

  const MetodoConsulta(this.valor);

  /// Valor del contrato (`NFC`, `CODIGO`, `PLACA`).
  final String valor;

  static MetodoConsulta desdeCodigo(String valor) =>
      MetodoConsulta.values.firstWhere((m) => m.valor == valor);
}

/// Espejo de `components.schemas.InfraccionSugerida`.
class InfraccionSugerida {
  const InfraccionSugerida({
    required this.minutosExcedidos,
    required this.montoCentavos,
    required this.cepo,
    required this.grua,
  });

  factory InfraccionSugerida.desdeJson(Json json) {
    return InfraccionSugerida(
      minutosExcedidos: leerEntero(json['minutos_excedidos']),
      montoCentavos: leerEntero(json['monto_centavos']),
      cepo: json['cepo'] as bool,
      grua: json['grua'] as bool,
    );
  }

  final int minutosExcedidos;
  final int montoCentavos;
  final bool cepo;
  final bool grua;
}

/// Espejo de `components.schemas.ConsultaFiscal`.
class ConsultaFiscal {
  const ConsultaFiscal({
    required this.consultadoPor,
    required this.vehiculo,
    required this.estadoFiscal,
    required this.consultadoEn,
    this.sesion,
    this.minutosExcedidos,
    this.infraccionSugerida,
  });

  factory ConsultaFiscal.desdeJson(Json json) {
    final Json? sesion = leerObjetoOpcional(json['sesion']);
    final Json? sugerida = leerObjetoOpcional(json['infraccion_sugerida']);
    return ConsultaFiscal(
      consultadoPor: MetodoConsulta.desdeCodigo(
        json['consultado_por'] as String,
      ),
      vehiculo: Vehiculo.desdeJson(leerObjeto(json['vehiculo'])),
      sesion: sesion == null ? null : SesionParqueo.desdeJson(sesion),
      estadoFiscal: EstadoSimert.desdeCodigo(json['estado_fiscal'] as String),
      minutosExcedidos: leerEnteroOpcional(json['minutos_excedidos']),
      infraccionSugerida: sugerida == null
          ? null
          : InfraccionSugerida.desdeJson(sugerida),
      consultadoEn: leerFecha(json['consultado_en']),
    );
  }

  final MetodoConsulta consultadoPor;
  final Vehiculo vehiculo;
  final SesionParqueo? sesion;
  final EstadoSimert estadoFiscal;
  final int? minutosExcedidos;
  final InfraccionSugerida? infraccionSugerida;
  final DateTime consultadoEn;
}

/// Espejo de `components.schemas.Infraccion`.
class Infraccion {
  const Infraccion({
    required this.id,
    required this.sesionId,
    required this.vehiculoId,
    required this.placa,
    required this.controladorId,
    required this.minutosExcedidos,
    required this.montoCentavos,
    required this.cepo,
    required this.grua,
    required this.estado,
    required this.creadaEn,
    this.observacion,
    this.evidenciaUrl,
  });

  factory Infraccion.desdeJson(Json json) {
    return Infraccion(
      id: json['id'] as String,
      sesionId: json['sesion_id'] as String,
      vehiculoId: json['vehiculo_id'] as String,
      placa: json['placa'] as String,
      controladorId: json['controlador_id'] as String,
      minutosExcedidos: leerEntero(json['minutos_excedidos']),
      montoCentavos: leerEntero(json['monto_centavos']),
      cepo: json['cepo'] as bool,
      grua: json['grua'] as bool,
      estado: json['estado'] as String,
      observacion: json['observacion'] as String?,
      evidenciaUrl: json['evidencia_url'] as String?,
      creadaEn: leerFecha(json['creada_en']),
    );
  }

  final String id;
  final String sesionId;
  final String vehiculoId;
  final String placa;
  final String controladorId;
  final int minutosExcedidos;
  final int montoCentavos;
  final bool cepo;
  final bool grua;

  /// `REGISTRADA`, `PAGADA` o `ANULADA`.
  final String estado;
  final String? observacion;
  final String? evidenciaUrl;
  final DateTime creadaEn;
}

/// Espejo de `components.schemas.Verificacion`.
class Verificacion {
  const Verificacion({
    required this.id,
    required this.vehiculoId,
    required this.placa,
    required this.metodo,
    required this.estadoFiscal,
    required this.creadaEn,
    this.tramoNombre,
  });

  factory Verificacion.desdeJson(Json json) {
    return Verificacion(
      id: json['id'] as String,
      vehiculoId: json['vehiculo_id'] as String,
      placa: json['placa'] as String,
      metodo: MetodoConsulta.desdeCodigo(json['metodo'] as String),
      estadoFiscal: EstadoSimert.desdeCodigo(json['estado_fiscal'] as String),
      tramoNombre: json['tramo_nombre'] as String?,
      creadaEn: leerFecha(json['creada_en']),
    );
  }

  final String id;
  final String vehiculoId;
  final String placa;
  final MetodoConsulta metodo;
  final EstadoSimert estadoFiscal;
  final String? tramoNombre;
  final DateTime creadaEn;
}

/// Espejo de `components.schemas.TurnoControlador`.
class TurnoControlador {
  const TurnoControlador({
    required this.id,
    required this.zonaCodigo,
    required this.zonaNombre,
    required this.inicioEn,
    required this.finEn,
  });

  factory TurnoControlador.desdeJson(Json json) {
    return TurnoControlador(
      id: json['id'] as String,
      zonaCodigo: json['zona_codigo'] as String,
      zonaNombre: json['zona_nombre'] as String,
      inicioEn: leerFecha(json['inicio_en']),
      finEn: leerFecha(json['fin_en']),
    );
  }

  final String id;
  final String zonaCodigo;
  final String zonaNombre;
  final DateTime inicioEn;
  final DateTime finEn;
}

/// Espejo de `components.schemas.ResumenFiscalizacion`.
class ResumenFiscalizacion {
  const ResumenFiscalizacion({
    required this.desdeEn,
    required this.verificados,
    required this.porEstado,
    this.turno,
  });

  factory ResumenFiscalizacion.desdeJson(Json json) {
    final Json? turno = leerObjetoOpcional(json['turno']);
    final Json porEstado = leerObjeto(json['por_estado']);
    return ResumenFiscalizacion(
      turno: turno == null ? null : TurnoControlador.desdeJson(turno),
      desdeEn: leerFecha(json['desde_en']),
      verificados: leerEntero(json['verificados']),
      porEstado: <EstadoSimert, int>{
        for (final EstadoSimert estado in EstadoSimert.values)
          estado: leerEnteroOpcional(porEstado[estado.etiqueta]) ?? 0,
      },
    );
  }

  final TurnoControlador? turno;
  final DateTime desdeEn;
  final int verificados;
  final Map<EstadoSimert, int> porEstado;
}
