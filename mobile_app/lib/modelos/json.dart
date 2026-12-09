/// Lectura tipada de JSON del contrato (`docs/openapi.yaml` v1.1.0).
///
/// Las fechas llegan en RFC 3339 UTC y se guardan en UTC; la conversión a
/// `America/Guayaquil` se hace solo al mostrar (`util/formato.dart`).
library;

typedef Json = Map<String, dynamic>;

DateTime leerFecha(Object? valor) => DateTime.parse(valor! as String).toUtc();

DateTime? leerFechaOpcional(Object? valor) =>
    valor == null ? null : leerFecha(valor);

int leerEntero(Object? valor) => (valor! as num).toInt();

int? leerEnteroOpcional(Object? valor) => (valor as num?)?.toInt();

double? leerDobleOpcional(Object? valor) => (valor as num?)?.toDouble();

Json leerObjeto(Object? valor) => (valor! as Map).cast<String, dynamic>();

Json? leerObjetoOpcional(Object? valor) =>
    valor == null ? null : leerObjeto(valor);

List<T> leerLista<T>(Object? valor, T Function(Json) convertir) {
  return <T>[
    for (final Object? elemento in (valor as List?) ?? const <Object?>[])
      convertir(leerObjeto(elemento)),
  ];
}

/// Respuesta paginada `{"items": [...], "siguiente_cursor": "..."}`.
class Pagina<T> {
  const Pagina({required this.items, this.siguienteCursor});

  factory Pagina.desdeJson(Json json, T Function(Json) convertir) {
    return Pagina<T>(
      items: leerLista<T>(json['items'], convertir),
      siguienteCursor: json['siguiente_cursor'] as String?,
    );
  }

  final List<T> items;
  final String? siguienteCursor;

  bool get hayMas => siguienteCursor != null;
}
