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

/// `InfraccionMotivo` (Reglamento SIMERT, Art. 6 y 14).
enum MotivoInfraccion {
  excesoTiempo('EXCESO_TIEMPO', 'Exceso de tiempo'),
  sinRegistro('SIN_REGISTRO', 'No registró la ocupación');

  const MotivoInfraccion(this.codigo, this.etiqueta);

  final String codigo;
  final String etiqueta;

  static MotivoInfraccion desdeCodigo(String codigo) =>
      MotivoInfraccion.values.firstWhere((m) => m.codigo == codigo);
}

/// `EvidenciaTipo`: las tres fotos obligatorias del Art. 14.
enum TipoEvidencia {
  incumplimiento('INCUMPLIMIENTO', 'Incumplimiento'),
  vehiculo('VEHICULO', 'Vehículo con placa y zona'),
  boletaFijada('BOLETA_FIJADA', 'Boleta en el parabrisas');

  const TipoEvidencia(this.codigo, this.etiqueta);

  final String codigo;
  final String etiqueta;

  static TipoEvidencia desdeCodigo(String codigo) =>
      TipoEvidencia.values.firstWhere((t) => t.codigo == codigo);
}

/// `InfraccionEstado` (Art. 15-17).
enum EstadoInfraccion {
  registrada('REGISTRADA', 'Notificada'),
  impugnada('IMPUGNADA', 'Impugnada'),
  pagada('PAGADA', 'Pagada'),
  remitidaComisaria('REMITIDA_COMISARIA', 'En la Comisaría'),
  anulada('ANULADA', 'Anulada');

  const EstadoInfraccion(this.codigo, this.etiqueta);

  final String codigo;
  final String etiqueta;

  static EstadoInfraccion desdeCodigo(String codigo) =>
      EstadoInfraccion.values.firstWhere((e) => e.codigo == codigo);
}

/// Espejo de `components.schemas.EvidenciaInfraccion`.
class EvidenciaInfraccion {
  const EvidenciaInfraccion({
    required this.tipo,
    required this.url,
    required this.creadaEn,
  });

  factory EvidenciaInfraccion.desdeJson(Json json) => EvidenciaInfraccion(
    tipo: TipoEvidencia.desdeCodigo(json['tipo'] as String),
    url: json['url'] as String,
    creadaEn: leerFecha(json['creada_en']),
  );

  final TipoEvidencia tipo;
  final String url;
  final DateTime creadaEn;
}

/// Espejo de `components.schemas.Infraccion` (boleta de notificación).
class Infraccion {
  const Infraccion({
    required this.id,
    required this.numeroBoleta,
    required this.motivo,
    required this.placa,
    required this.controladorId,
    required this.minutosExcedidos,
    required this.montoCentavos,
    required this.cepo,
    required this.grua,
    required this.estado,
    required this.vencePlazoEn,
    required this.plazoVigente,
    required this.creadaEn,
    this.sesionId,
    this.vehiculoId,
    this.observacion,
    this.evidenciaUrl,
    this.evidencias = const <EvidenciaInfraccion>[],
    this.evidenciaCompleta = false,
    this.pagadaEn,
    this.motivoEstado,
  });

  factory Infraccion.desdeJson(Json json) {
    return Infraccion(
      id: json['id'] as String,
      numeroBoleta: leerEntero(json['numero_boleta']),
      motivo: MotivoInfraccion.desdeCodigo(
        json['motivo'] as String? ?? 'EXCESO_TIEMPO',
      ),
      sesionId: json['sesion_id'] as String?,
      vehiculoId: json['vehiculo_id'] as String?,
      placa: json['placa'] as String,
      controladorId: json['controlador_id'] as String,
      minutosExcedidos: leerEntero(json['minutos_excedidos']),
      montoCentavos: leerEntero(json['monto_centavos']),
      cepo: json['cepo'] as bool,
      grua: json['grua'] as bool,
      estado: EstadoInfraccion.desdeCodigo(json['estado'] as String),
      observacion: json['observacion'] as String?,
      evidenciaUrl: json['evidencia_url'] as String?,
      evidencias: json['evidencias'] == null
          ? const <EvidenciaInfraccion>[]
          : leerLista(json['evidencias'], EvidenciaInfraccion.desdeJson),
      evidenciaCompleta: json['evidencia_completa'] as bool? ?? false,
      vencePlazoEn: leerFecha(json['vence_plazo_en']),
      plazoVigente: json['plazo_vigente'] as bool? ?? false,
      pagadaEn: leerFechaOpcional(json['pagada_en']),
      motivoEstado: json['motivo_estado'] as String?,
      creadaEn: leerFecha(json['creada_en']),
    );
  }

  final String id;
  final int numeroBoleta;
  final MotivoInfraccion motivo;
  final String? sesionId;
  final String? vehiculoId;
  final String placa;
  final String controladorId;
  final int minutosExcedidos;
  final int montoCentavos;
  final bool cepo;
  final bool grua;
  final EstadoInfraccion estado;
  final String? observacion;

  /// Obsoleta desde v1.3.0: foto `INCUMPLIMIENTO`.
  final String? evidenciaUrl;
  final List<EvidenciaInfraccion> evidencias;
  final bool evidenciaCompleta;
  final DateTime vencePlazoEn;
  final bool plazoVigente;
  final DateTime? pagadaEn;
  final String? motivoEstado;
  final DateTime creadaEn;

  /// Tipos de foto que ya tiene la boleta.
  Set<TipoEvidencia> get tiposConFoto => <TipoEvidencia>{
    for (final EvidenciaInfraccion e in evidencias) e.tipo,
  };

  /// "B-000123".
  String get numeroVisible => 'B-${numeroBoleta.toString().padLeft(6, '0')}';

  /// El propietario puede pagarla desde la app (Art. 16 y 17 num. 4).
  bool get pagable =>
      (estado == EstadoInfraccion.registrada && plazoVigente) ||
      estado == EstadoInfraccion.impugnada;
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
