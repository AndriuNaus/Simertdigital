import 'package:flutter_test/flutter_test.dart';
import 'package:simert_movil/util/formato.dart';

void main() {
  test('formatoMoneda trabaja en centavos enteros', () {
    expect(formatoMoneda(1250), r'$12.50');
    expect(formatoMoneda(25), r'$0.25');
    expect(formatoMoneda(0), r'$0.00');
    expect(formatoMoneda(-75), r'-$0.75');
  });

  test('parsearMontoCentavos respeta 100–50000 ¢ sin usar double', () {
    expect(parsearMontoCentavos('5'), 500);
    expect(parsearMontoCentavos('5,5'), 550);
    expect(parsearMontoCentavos('12.34'), 1234);
    expect(parsearMontoCentavos('0.99'), isNull);
    expect(parsearMontoCentavos('500.01'), isNull);
    expect(parsearMontoCentavos('abc'), isNull);
    expect(parsearMontoCentavos('1.234'), isNull);
  });

  test('normaliza placas y códigos impresos', () {
    expect(normalizarPlaca('pbx1234'), 'PBX-1234');
    expect(normalizarPlaca('ABC-123'), 'ABC-123');
    expect(normalizarPlaca('AB-1234'), isNull);
    expect(normalizarCodigoImpreso('lj7f3k92qd'), 'LJ-7F3K-92QD');
    expect(normalizarCodigoImpreso('LJ-7F3K-92Q'), isNull);
  });

  test('las horas del servidor (UTC) se muestran en hora de Loja', () {
    final DateTime venceEn = DateTime.utc(2026, 12, 3, 21, 42);
    expect(formatoHora(venceEn), '16:42');
    expect(
      formatoFechaCorta(venceEn, ahora: DateTime.utc(2026, 12, 3, 23)),
      'Hoy, 16:42',
    );
  });

  test('cuenta regresiva y duraciones', () {
    expect(
      formatoCuentaRegresiva(const Duration(minutes: 42, seconds: 18)),
      '42:18',
    );
    expect(
      formatoCuentaRegresiva(const Duration(hours: 1, minutes: 2)),
      '1:02:00',
    );
    expect(formatoCuentaRegresiva(const Duration(seconds: -5)), '00:00');
    expect(formatoDuracion(const Duration(minutes: 120)), '2 h 00 min');
  });
}
