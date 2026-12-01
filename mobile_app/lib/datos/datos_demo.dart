import '../modelos/estado_simert.dart';
import '../modelos/vehiculo.dart';

/// Datos de demostración alineados a la Ordenanza 050-2022 y a los 11 tramos
/// de la calle 18 de Noviembre (Zona A). No sustituyen al backend: permiten
/// defender la UI de GPE S6 sin red.
const VehiculoConductor vehiculoConductorDemo = VehiculoConductor(
  placa: 'PBX-1234',
  marcaModelo: 'Toyota Corolla 2021',
  color: 'Blanco perla',
  nfcUid: '04:A2:7B:9C:11:60:80',
  tramo: 'Ramón Pinto – Sucre',
);

/// Movimientos recientes de la billetera virtual del conductor.
class MovimientoDemo {
  const MovimientoDemo({
    required this.titulo,
    required this.detalle,
    required this.monto,
    required this.esCredito,
  });

  final String titulo;
  final String detalle;
  final double monto;
  final bool esCredito;
}

const List<MovimientoDemo> movimientosDemo = <MovimientoDemo>[
  MovimientoDemo(
    titulo: 'Parqueo Zona A',
    detalle: 'Hoy · Calle 18 de Noviembre',
    monto: -0.50,
    esCredito: false,
  ),
  MovimientoDemo(
    titulo: 'Recarga SIM-4821',
    detalle: 'Ayer · Conciliación Banco de Loja',
    monto: 5.00,
    esCredito: true,
  ),
  MovimientoDemo(
    titulo: 'Parqueo Zona A',
    detalle: 'Ayer · 1 h 30 min',
    monto: -0.75,
    esCredito: false,
  ),
];

/// Vehículos fiscalizados por el controlador municipal (RF-04).
///
/// [ahora] permite calcular permanencias y últimas lecturas relativas para
/// que la demo siempre se vea reciente.
List<VehiculoFiscalizado> vehiculosFiscalizadosDemo(DateTime ahora) {
  return <VehiculoFiscalizado>[
    VehiculoFiscalizado(
      placa: 'PBX-1234',
      propietario: 'María Jaramillo',
      marcaModelo: 'Toyota Corolla 2021',
      color: 'Blanco perla',
      nfcUid: '04:A2:7B:9C:11:60:80',
      tramo: 'Ramón Pinto – Sucre',
      zona: 'Zona A',
      estado: EstadoSimert.activo,
      permanencia: const Duration(minutes: 42),
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 1)),
    ),
    VehiculoFiscalizado(
      placa: 'LBA-5678',
      propietario: 'Luis Contento',
      marcaModelo: 'Chevrolet Aveo 2019',
      color: 'Gris plata',
      nfcUid: '04:B1:3C:88:24:91:05',
      tramo: 'Sucre – Bolívar',
      zona: 'Zona A',
      estado: EstadoSimert.enGracia,
      permanencia: const Duration(hours: 2, minutes: 8),
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 3)),
    ),
    VehiculoFiscalizado(
      placa: 'PCD-9081',
      propietario: 'Ana Toledo',
      marcaModelo: 'Hyundai Accent 2020',
      color: 'Azul',
      nfcUid: '04:C4:9D:12:73:AA:31',
      tramo: 'Bolívar – 10 de Agosto',
      zona: 'Zona A',
      estado: EstadoSimert.vencido,
      permanencia: const Duration(hours: 3, minutes: 12),
      deuda: 3.00,
      ultimaLectura: ahora.subtract(const Duration(minutes: 7)),
    ),
    VehiculoFiscalizado(
      placa: 'PBZ-4420',
      propietario: 'Jorge Pineda',
      marcaModelo: 'Kia Rio 2018',
      color: 'Rojo',
      nfcUid: '04:D7:1E:55:0C:42:B9',
      tramo: '10 de Agosto – Rocafuerte',
      zona: 'Zona A',
      estado: EstadoSimert.sinSesion,
      permanencia: Duration.zero,
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 12)),
    ),
    VehiculoFiscalizado(
      placa: 'LBB-7712',
      propietario: 'Carla Ordóñez',
      marcaModelo: 'Nissan Versa 2022',
      color: 'Blanco',
      nfcUid: '04:E9:6A:3F:17:8B:C4',
      tramo: 'Rocafuerte – Valdivieso',
      zona: 'Zona A',
      estado: EstadoSimert.activo,
      permanencia: const Duration(minutes: 18),
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 2)),
    ),
    VehiculoFiscalizado(
      placa: 'PCE-3345',
      propietario: 'Diego Chalán',
      marcaModelo: 'Mazda 3 2017',
      color: 'Negro',
      nfcUid: '04:F2:5B:70:9E:13:D8',
      tramo: 'Valdivieso – Juan José Peña',
      zona: 'Zona A',
      estado: EstadoSimert.vencido,
      permanencia: const Duration(hours: 4, minutes: 40),
      deuda: 10.00,
      ultimaLectura: ahora.subtract(const Duration(minutes: 20)),
    ),
    VehiculoFiscalizado(
      placa: 'LBC-1290',
      propietario: 'Paola Vega',
      marcaModelo: 'Suzuki Swift 2023',
      color: 'Amarillo',
      nfcUid: '04:0A:8C:21:64:F7:2E',
      tramo: 'Ramón Pinto – Sucre',
      zona: 'Zona A',
      estado: EstadoSimert.activo,
      permanencia: const Duration(hours: 1, minutes: 5),
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 4)),
    ),
    VehiculoFiscalizado(
      placa: 'PBF-8899',
      propietario: 'Andrés Cuenca',
      marcaModelo: 'Volkswagen Gol 2019',
      color: 'Verde',
      nfcUid: '04:1B:4D:99:30:5A:6C',
      tramo: 'Sucre – Bolívar',
      zona: 'Zona A',
      estado: EstadoSimert.enGracia,
      permanencia: const Duration(hours: 2, minutes: 3),
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 6)),
    ),
    VehiculoFiscalizado(
      placa: 'LBD-6655',
      propietario: 'Rosa Merchán',
      marcaModelo: 'Renault Logan 2021',
      color: 'Beige',
      nfcUid: '04:2C:7E:14:85:B3:0F',
      tramo: 'Bolívar – 10 de Agosto',
      zona: 'Zona A',
      estado: EstadoSimert.sinSesion,
      permanencia: Duration.zero,
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 15)),
    ),
    VehiculoFiscalizado(
      placa: 'PBG-2210',
      propietario: 'Miguel Ángel Soto',
      marcaModelo: 'Honda Civic 2020',
      color: 'Plata',
      nfcUid: '04:3D:9F:62:41:C8:7A',
      tramo: '10 de Agosto – Rocafuerte',
      zona: 'Zona A',
      estado: EstadoSimert.activo,
      permanencia: const Duration(minutes: 25),
      deuda: 0,
      ultimaLectura: ahora.subtract(const Duration(minutes: 1)),
    ),
  ];
}
