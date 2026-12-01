import 'package:flutter/material.dart';

import '../modelos/estado_simert.dart';
import '../tema/tema_app.dart';

/// Insignia semántica de estado del SIMERT.
///
/// Fondo y texto salen de [SimertEstadoColors]; la tipografía, de
/// `Theme.of(context).textTheme`. El par de colores cumple WCAG AA.
class InsigniaEstado extends StatelessWidget {
  const InsigniaEstado({
    super.key,
    required this.estado,
    this.densa = false,
  });

  final EstadoSimert estado;

  /// Reduce el padding para listas densas sin fijar alturas.
  final bool densa;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertEstadoColors colores =
        tema.extension<SimertEstadoColors>()!;
    final ({Color fondo, Color texto}) par = colores.coloresPara(estado);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: densa ? 8 : 10,
        vertical: densa ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: par.fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: par.texto.withValues(alpha: 0.35)),
      ),
      child: Text(
        estado.etiqueta,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: (densa ? tema.textTheme.labelSmall : tema.textTheme.labelMedium)
            ?.copyWith(
          color: par.texto,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
