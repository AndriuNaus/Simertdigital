import 'json.dart';

/// `MovimientoBilletera.tipo`.
enum TipoMovimiento { credito, debito }

/// `MovimientoBilletera.concepto`.
enum ConceptoMovimiento {
  recarga('RECARGA', 'Recarga de saldo'),
  parqueo('PARQUEO', 'Parqueo'),
  reembolso('REEMBOLSO', 'Reembolso de parqueo'),
  ajuste('AJUSTE', 'Ajuste'),
  reverso('REVERSO', 'Reverso'),
  multa('MULTA', 'Pago de multa SIMERT');

  const ConceptoMovimiento(this.codigo, this.etiqueta);

  final String codigo;
  final String etiqueta;

  static ConceptoMovimiento desdeCodigo(String codigo) =>
      ConceptoMovimiento.values.firstWhere((c) => c.codigo == codigo);
}

/// Espejo de `components.schemas.MovimientoBilletera`.
class MovimientoBilletera {
  const MovimientoBilletera({
    required this.id,
    required this.tipo,
    required this.montoCentavos,
    required this.saldoResultanteCentavos,
    required this.concepto,
    required this.creadoEn,
    this.referencia,
  });

  factory MovimientoBilletera.desdeJson(Json json) {
    return MovimientoBilletera(
      id: json['id'] as String,
      tipo: json['tipo'] == 'CREDITO'
          ? TipoMovimiento.credito
          : TipoMovimiento.debito,
      montoCentavos: leerEntero(json['monto_centavos']),
      saldoResultanteCentavos: leerEntero(json['saldo_resultante_centavos']),
      concepto: ConceptoMovimiento.desdeCodigo(json['concepto'] as String),
      referencia: json['referencia'] as String?,
      creadoEn: leerFecha(json['creado_en']),
    );
  }

  final String id;
  final TipoMovimiento tipo;
  final int montoCentavos;
  final int saldoResultanteCentavos;
  final ConceptoMovimiento concepto;
  final String? referencia;
  final DateTime creadoEn;

  bool get esCredito => tipo == TipoMovimiento.credito;
}

/// Espejo de `components.schemas.Billetera`.
class Billetera {
  const Billetera({
    required this.usuarioId,
    required this.saldoCentavos,
    required this.actualizadoEn,
    required this.ultimosMovimientos,
  });

  factory Billetera.desdeJson(Json json) {
    return Billetera(
      usuarioId: json['usuario_id'] as String,
      saldoCentavos: leerEntero(json['saldo_centavos']),
      actualizadoEn: leerFecha(json['actualizado_en']),
      ultimosMovimientos: leerLista(
        json['ultimos_movimientos'],
        MovimientoBilletera.desdeJson,
      ),
    );
  }

  final String usuarioId;
  final int saldoCentavos;
  final DateTime actualizadoEn;
  final List<MovimientoBilletera> ultimosMovimientos;
}

/// `OrdenRecarga.estado`.
enum EstadoOrden {
  pendiente('PENDIENTE'),
  pagada('PAGADA'),
  expirada('EXPIRADA'),
  anulada('ANULADA');

  const EstadoOrden(this.codigo);

  final String codigo;

  static EstadoOrden desdeCodigo(String codigo) =>
      EstadoOrden.values.firstWhere((e) => e.codigo == codigo);
}

/// Espejo de `components.schemas.OrdenRecarga`. El código `SIM-XXXX` lo
/// genera el servidor; la app nunca lo inventa.
class OrdenRecarga {
  const OrdenRecarga({
    required this.id,
    required this.codigo,
    required this.montoCentavos,
    required this.estado,
    required this.expiraEn,
    required this.creadaEn,
    this.pagadaEn,
  });

  factory OrdenRecarga.desdeJson(Json json) {
    return OrdenRecarga(
      id: json['id'] as String,
      codigo: json['codigo'] as String,
      montoCentavos: leerEntero(json['monto_centavos']),
      estado: EstadoOrden.desdeCodigo(json['estado'] as String),
      expiraEn: leerFecha(json['expira_en']),
      creadaEn: leerFecha(json['creada_en']),
      pagadaEn: leerFechaOpcional(json['pagada_en']),
    );
  }

  final String id;
  final String codigo;
  final int montoCentavos;
  final EstadoOrden estado;
  final DateTime expiraEn;
  final DateTime creadaEn;
  final DateTime? pagadaEn;
}
