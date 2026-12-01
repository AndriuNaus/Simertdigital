import 'package:flutter/material.dart';

import '../modelos/estado_simert.dart';
import '../widgets/insignia_estado.dart';

/// Pantalla de inicio: resumen operativo y demostración de los colores
/// semánticos del tema.
class PantallaInicio extends StatelessWidget {
  const PantallaInicio({
    super.key,
    required this.onIrAConductor,
    required this.onIrAControlador,
  });

  final VoidCallback onIrAConductor;
  final VoidCallback onIrAControlador;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;

    final double anchoVentana = MediaQuery.sizeOf(context).width;
    final String claseVentana = anchoVentana < 600
        ? 'Compact'
        : anchoVentana < 840
            ? 'Medium'
            : 'Expanded';
    final String navegacion = anchoVentana < 600
        ? 'NavigationBar inferior'
        : 'NavigationRail lateral';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          esquema.primaryContainer,
                          esquema.secondaryContainer,
                        ],
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: esquema.primary,
                          foregroundColor: esquema.onPrimary,
                          child: const Icon(Icons.local_parking, size: 30),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'SIMERT Digital',
                                softWrap: true,
                                style: textos.headlineSmall?.copyWith(
                                  color: esquema.onSurface,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Estacionamiento regulado · Municipio de Loja',
                                softWrap: true,
                                style: textos.bodyMedium?.copyWith(
                                  color: esquema.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Indicadores de operación',
                  style: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const _Indicadores(),
                const SizedBox(height: 20),
                Text(
                  'Estados de fiscalización',
                  style: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const _TarjetaEstados(),
                const SizedBox(height: 20),
                Text(
                  'Diseño adaptable',
                  style: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(Icons.devices_outlined, color: esquema.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Ancho actual: '
                                '${anchoVentana.toStringAsFixed(0)} dp · '
                                'ventana $claseVentana',
                                softWrap: true,
                                style: textos.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Navegación activa: $navegacion. '
                                'Cortes Material 3: 600 dp (compact/medium), '
                                '840 dp (medium/expanded) y 480 dp dentro de '
                                'la tarjeta de sesión del conductor.',
                                softWrap: true,
                                style: textos.bodySmall?.copyWith(
                                  color: esquema.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Accesos rápidos',
                  style: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, restricciones) {
                    const double separacion = 12;
                    final bool dosColumnas = restricciones.maxWidth >= 560;
                    final double anchoTarjeta = dosColumnas
                        ? (restricciones.maxWidth - separacion) / 2
                        : restricciones.maxWidth;
                    return Wrap(
                      spacing: separacion,
                      runSpacing: separacion,
                      children: <Widget>[
                        SizedBox(
                          width: anchoTarjeta,
                          child: _AccesoRapido(
                            icono: Icons.directions_car_outlined,
                            titulo: 'Soy conductor',
                            descripcion:
                                'Saldo virtual, recarga y sesión de parqueo '
                                'validada por geocerca GPS.',
                            onTap: onIrAConductor,
                          ),
                        ),
                        SizedBox(
                          width: anchoTarjeta,
                          child: _AccesoRapido(
                            icono: Icons.verified_user_outlined,
                            titulo: 'Soy controlador',
                            descripcion:
                                'Lectura NFC del parabrisas y búsqueda manual '
                                'por placa en los tramos de la Zona A.',
                            onTap: onIrAControlador,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Indicadores extends StatelessWidget {
  const _Indicadores();

  static const List<({IconData icono, String etiqueta, String valor, String detalle})>
      _kpis = <({IconData icono, String etiqueta, String valor, String detalle})>[
    (
      icono: Icons.pie_chart_outline,
      etiqueta: 'Ocupación Zona A',
      valor: '68 %',
      detalle: '11 tramos · 18 de Noviembre',
    ),
    (
      icono: Icons.local_parking_outlined,
      etiqueta: 'Sesiones activas',
      valor: '42',
      detalle: '8 dentro del tiempo de gracia',
    ),
    (
      icono: Icons.account_balance_wallet_outlined,
      etiqueta: 'Recaudado hoy',
      valor: r'$128.50',
      detalle: 'Conciliado desde correo bancario',
    ),
    (
      icono: Icons.report_outlined,
      etiqueta: 'Infracciones',
      valor: '3',
      detalle: '1 con cepo · 0 con grúa',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;

    return LayoutBuilder(
      builder: (context, restricciones) {
        const double separacion = 12;
        final int columnas = restricciones.maxWidth >= 760
            ? 4
            : restricciones.maxWidth >= 460
                ? 2
                : 1;
        final double ancho =
            (restricciones.maxWidth - separacion * (columnas - 1)) / columnas;

        return Wrap(
          spacing: separacion,
          runSpacing: separacion,
          children: <Widget>[
            for (final kpi in _kpis)
              SizedBox(
                width: ancho,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(kpi.icono, size: 20, color: esquema.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                kpi.etiqueta,
                                softWrap: true,
                                style: textos.labelMedium?.copyWith(
                                  color: esquema.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          kpi.valor,
                          softWrap: true,
                          style: textos.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          kpi.detalle,
                          softWrap: true,
                          style: textos.bodySmall?.copyWith(
                            color: esquema.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TarjetaEstados extends StatelessWidget {
  const _TarjetaEstados();

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Colores semánticos del tema con contraste WCAG AA '
              '(≥ 4.5:1) en modo claro y oscuro.',
              softWrap: true,
              style: textos.bodySmall?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            for (final EstadoSimert estado in EstadoSimert.values)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    InsigniaEstado(estado: estado),
                    const SizedBox(height: 4),
                    Text(
                      estado.descripcion,
                      softWrap: true,
                      style: textos.bodySmall?.copyWith(
                        color: esquema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccesoRapido extends StatelessWidget {
  const _AccesoRapido({
    required this.icono,
    required this.titulo,
    required this.descripcion,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String descripcion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final TextTheme textos = tema.textTheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: esquema.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: esquema.onSecondaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      titulo,
                      softWrap: true,
                      style: textos.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      descripcion,
                      softWrap: true,
                      style: textos.bodySmall?.copyWith(
                        color: esquema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: esquema.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
