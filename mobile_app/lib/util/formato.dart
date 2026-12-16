/// Utilidades de formato sin dependencias externas.
///
/// Dinero siempre en centavos `int` (CONVENCIONES §3) y fechas en UTC que se
/// convierten a `America/Guayaquil` (GMT-5, sin horario de verano) solo al
/// mostrarlas (CONVENCIONES §2).
library;

String dosDigitos(int valor) => valor.toString().padLeft(2, '0');

/// Hora de Loja a partir de una fecha UTC del servidor.
DateTime aHoraLoja(DateTime fecha) =>
    fecha.toUtc().subtract(const Duration(hours: 5));

/// `HH:mm` (24 h) en hora de Loja.
String formatoHora(DateTime fecha) {
  final DateTime local = aHoraLoja(fecha);
  return '${dosDigitos(local.hour)}:${dosDigitos(local.minute)}';
}

const List<String> _meses = <String>[
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// `Hoy, 15:42`, `Ayer, 09:10` o `16 nov, 11:05` en hora de Loja.
String formatoFechaCorta(DateTime fecha, {required DateTime ahora}) {
  final DateTime local = aHoraLoja(fecha);
  final DateTime hoy = aHoraLoja(ahora);
  final DateTime diaLocal = DateTime.utc(local.year, local.month, local.day);
  final DateTime diaHoy = DateTime.utc(hoy.year, hoy.month, hoy.day);
  final int dias = diaHoy.difference(diaLocal).inDays;
  final String hora = '${dosDigitos(local.hour)}:${dosDigitos(local.minute)}';
  if (dias == 0) {
    return 'Hoy, $hora';
  }
  if (dias == 1) {
    return 'Ayer, $hora';
  }
  return '${local.day} ${_meses[local.month - 1]}, $hora';
}

/// `30 dic 2026` en hora de Loja (plazos de las boletas).
String formatoFecha(DateTime fecha) {
  final DateTime local = aHoraLoja(fecha);
  return '${local.day} ${_meses[local.month - 1]} ${local.year}';
}

/// Duración legible: `1 h 05 min`, `42 min` o `—`.
String formatoDuracion(Duration duracion) {
  if (duracion.inMinutes <= 0) {
    return '—';
  }
  final int horas = duracion.inHours;
  final int minutos = duracion.inMinutes.remainder(60);
  if (horas == 0) {
    return '$minutos min';
  }
  return '$horas h ${dosDigitos(minutos)} min';
}

/// Cuenta regresiva `1:42:05` o `42:18`.
String formatoCuentaRegresiva(Duration restante) {
  final Duration valor = restante.isNegative ? Duration.zero : restante;
  final int horas = valor.inHours;
  final String minutos = dosDigitos(valor.inMinutes.remainder(60));
  final String segundos = dosDigitos(valor.inSeconds.remainder(60));
  return horas > 0 ? '$horas:$minutos:$segundos' : '$minutos:$segundos';
}

/// Monto en dólares a partir de centavos: `1250 → $12.50`.
String formatoMoneda(int centavos) {
  final String signo = centavos < 0 ? '-' : '';
  final int absoluto = centavos.abs();
  return '$signo\$${absoluto ~/ 100}.${dosDigitos(absoluto % 100)}';
}

/// Convierte el texto del campo de recarga en centavos válidos o `null`.
///
/// Acepta `5`, `5.5`, `5,50`. Rango de `OrdenRecargaCrear`: 100–50000 ¢.
/// No usa `double` para no perder precisión.
int? parsearMontoCentavos(String texto) {
  final String limpio = texto.trim().replaceAll(',', '.');
  final RegExpMatch? partes = RegExp(r'^(\d{1,3})(?:\.(\d{1,2}))?$')
      .firstMatch(limpio);
  if (partes == null) {
    return null;
  }
  final int dolares = int.parse(partes.group(1)!);
  final String decimales = (partes.group(2) ?? '0').padRight(2, '0');
  final int centavos = dolares * 100 + int.parse(decimales);
  if (centavos < 100 || centavos > 50000) {
    return null;
  }
  return centavos;
}

/// Placa normalizada (`pbx1234` → `PBX-1234`) o `null` si no cumple
/// `^[A-Z]{3}-[0-9]{3,4}$`.
String? normalizarPlaca(String texto) {
  final String limpio = texto.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  final RegExpMatch? partes = RegExp(r'^([A-Z]{3})([0-9]{3,4})$')
      .firstMatch(limpio);
  if (partes == null) {
    return null;
  }
  return '${partes.group(1)}-${partes.group(2)}';
}

/// Código impreso normalizado (`lj7f3k92qd` → `LJ-7F3K-92QD`) o `null`.
String? normalizarCodigoImpreso(String texto) {
  final String limpio = texto.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  final RegExpMatch? partes = RegExp(r'^LJ([A-Z0-9]{4})([A-Z0-9]{4})$')
      .firstMatch(limpio);
  if (partes == null) {
    return null;
  }
  return 'LJ-${partes.group(1)}-${partes.group(2)}';
}

/// Duración compacta para tarifas: `30 min`, `1 h`, `1 h 30 min`, `2 h`.
String formatoDuracionCorta(Duration duracion) {
  final int horas = duracion.inHours;
  final int minutos = duracion.inMinutes.remainder(60);
  if (horas == 0) {
    return '$minutos min';
  }
  return minutos == 0 ? '$horas h' : '$horas h $minutos min';
}
