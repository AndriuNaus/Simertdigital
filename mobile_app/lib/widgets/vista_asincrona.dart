import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../datos/api/error_api.dart';

/// Pinta un `AsyncValue` de Riverpod con estados de carga y error comunes.
class VistaAsincrona<T> extends StatelessWidget {
  const VistaAsincrona({
    super.key,
    required this.valor,
    required this.datos,
    this.alReintentar,
  });

  final AsyncValue<T> valor;
  final Widget Function(T datos) datos;
  final VoidCallback? alReintentar;

  @override
  Widget build(BuildContext context) {
    return switch (valor) {
      AsyncData<T>(:final T value) => datos(value),
      AsyncError<T>(:final Object error) => TarjetaError(
        error: error,
        alReintentar: alReintentar,
      ),
      _ => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

/// Error de la API con el mensaje del servidor y botón de reintento.
class TarjetaError extends StatelessWidget {
  const TarjetaError({super.key, required this.error, this.alReintentar});

  final Object error;
  final VoidCallback? alReintentar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;
    final bool sinConexion =
        error is ErrorApi && (error as ErrorApi).sinConexion;

    return Card(
      color: esquema.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  sinConexion ? Icons.cloud_off_outlined : Icons.error_outline,
                  color: esquema.onErrorContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    mensajeDeError(error),
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: esquema.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            if (alReintentar != null) ...<Widget>[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: alReintentar,
                  style: TextButton.styleFrom(
                    foregroundColor: esquema.onErrorContainer,
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Contenedor estándar de pantalla: scroll, ancho máximo y márgenes.
class CuerpoPantalla extends StatelessWidget {
  const CuerpoPantalla({
    super.key,
    required this.children,
    this.alRefrescar,
    this.anchoMaximo = 720,
  });

  final List<Widget> children;
  final Future<void> Function()? alRefrescar;
  final double anchoMaximo;

  @override
  Widget build(BuildContext context) {
    final Widget lista = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: anchoMaximo),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
    if (alRefrescar == null) {
      return lista;
    }
    return RefreshIndicator(onRefresh: alRefrescar!, child: lista);
  }
}

/// Fila "etiqueta / valor" de las tarjetas de detalle.
class DatoDetalle extends StatelessWidget {
  const DatoDetalle({super.key, required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          etiqueta,
          style: tema.textTheme.labelMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Muestra un mensaje breve en la parte inferior.
void mostrarMensaje(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensaje)));
}

/// Espera un futuro de recarga ignorando su error: la vista ya lo muestra.
Future<void> esperarSinError(Future<Object?> futuro) async {
  try {
    await futuro;
  } on Object {
    // El error queda en el AsyncValue del proveedor.
  }
}
