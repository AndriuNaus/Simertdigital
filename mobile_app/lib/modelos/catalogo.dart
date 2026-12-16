import 'json.dart';

/// Espejo de `components.schemas.Zona`.
class Zona {
  const Zona({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.tarifaHoraCentavos,
    required this.tarifaBloqueCentavos,
    required this.bloqueMinutos,
    required this.maximoMinutos,
    required this.graciaMinutos,
  });

  factory Zona.desdeJson(Json json) {
    return Zona(
      id: json['id'] as String,
      codigo: json['codigo'] as String,
      nombre: json['nombre'] as String,
      tarifaHoraCentavos: leerEntero(json['tarifa_hora_centavos']),
      tarifaBloqueCentavos: leerEntero(json['tarifa_bloque_centavos']),
      bloqueMinutos: leerEntero(json['bloque_minutos']),
      maximoMinutos: leerEntero(json['maximo_minutos']),
      graciaMinutos: leerEntero(json['gracia_minutos']),
    );
  }

  final String id;
  final String codigo;
  final String nombre;
  final int tarifaHoraCentavos;
  final int tarifaBloqueCentavos;
  final int bloqueMinutos;
  final int maximoMinutos;
  final int graciaMinutos;

  /// Precio de [fracciones] fracciones (Res. 33-A-2025, Art. 12): fracciones
  /// de 12,5 ¢ redondeadas una sola vez al centavo superior (13, 25, 38, 50…),
  /// igual que `costo_fracciones` del backend.
  int costoFracciones(int fracciones) => bloqueMinutos == 0
      ? 0
      : (fracciones * tarifaHoraCentavos * bloqueMinutos + 59) ~/ 60;

  /// Reserva que se debita al iniciar: todas las fracciones del máximo
  /// continuo (Zona A: 8 × 15 min = 100 ¢; Zona B: 6 × 30 min = 75 ¢).
  int get reservaMaximaCentavos =>
      bloqueMinutos == 0 ? 0 : costoFracciones(maximoMinutos ~/ bloqueMinutos);
}

/// Espejo de `components.schemas.Tramo`. La geocerca llega como GeoJSON
/// `Polygon` con coordenadas `[longitud, latitud]`.
class Tramo {
  const Tramo({
    required this.id,
    required this.zonaCodigo,
    required this.nombre,
    required this.capacidadCajones,
    required this.geocerca,
    this.desdeCalle,
    this.hastaCalle,
    this.longitudM,
  });

  factory Tramo.desdeJson(Json json) {
    final Json geocerca = leerObjeto(json['geocerca']);
    final List<Object?> anillos = geocerca['coordinates'] as List<Object?>;
    final List<Object?> exterior = anillos.isEmpty
        ? const <Object?>[]
        : anillos.first! as List<Object?>;
    return Tramo(
      id: json['id'] as String,
      zonaCodigo: json['zona_codigo'] as String,
      nombre: json['nombre'] as String,
      desdeCalle: json['desde_calle'] as String?,
      hastaCalle: json['hasta_calle'] as String?,
      capacidadCajones: leerEntero(json['capacidad_cajones']),
      longitudM: leerDobleOpcional(json['longitud_m']),
      geocerca: <({double longitud, double latitud})>[
        for (final Object? punto in exterior)
          (
            longitud: ((punto! as List<Object?>)[0]! as num).toDouble(),
            latitud: ((punto as List<Object?>)[1]! as num).toDouble(),
          ),
      ],
    );
  }

  final String id;
  final String zonaCodigo;
  final String nombre;
  final String? desdeCalle;
  final String? hastaCalle;
  final int capacidadCajones;
  final double? longitudM;

  /// Anillo exterior de la geocerca (buffer de 15 m sobre el eje).
  final List<({double longitud, double latitud})> geocerca;

  /// Indicación previa en la app (ray casting). La validación que cuenta es
  /// la del servidor con PostGIS (`ST_DWithin` 15 m).
  bool contiene(double latitud, double longitud) {
    bool dentro = false;
    for (int i = 0, j = geocerca.length - 1; i < geocerca.length; j = i++) {
      final a = geocerca[i];
      final b = geocerca[j];
      final bool cruza =
          (a.latitud > latitud) != (b.latitud > latitud) &&
          longitud <
              (b.longitud - a.longitud) *
                      (latitud - a.latitud) /
                      (b.latitud - a.latitud) +
                  a.longitud;
      if (cruza) {
        dentro = !dentro;
      }
    }
    return dentro;
  }
}
