/// Utilidades de formato sin dependencias externas.
library;

String dosDigitos(int valor) => valor.toString().padLeft(2, '0');

/// `HH:mm` en formato de 24 horas.
String formatoHora(DateTime fecha) {
  return '${dosDigitos(fecha.hour)}:${dosDigitos(fecha.minute)}';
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

/// Monto en dólares con dos decimales: `$12.50`.
String formatoMoneda(double monto) => '\$${monto.toStringAsFixed(2)}';

/// Convierte el texto del campo de recarga en un monto válido o `null`.
double? parsearMonto(String texto) {
  final String limpio = texto.trim().replaceAll(',', '.');
  final double? valor = double.tryParse(limpio);
  if (valor == null || valor < 1 || valor > 500) {
    return null;
  }
  return valor;
}
