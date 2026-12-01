import 'package:flutter/material.dart';

/// Etiqueta suave (no semántica de estado) construida solo con el
/// `ColorScheme` del tema. Se usa para "NFC vinculado", "Zona A", etc.
class EtiquetaSuave extends StatelessWidget {
  const EtiquetaSuave({
    super.key,
    required this.icono,
    required this.texto,
  });

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final ColorScheme esquema = tema.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: esquema.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 2,
        children: <Widget>[
          Icon(icono, size: 16, color: esquema.onSecondaryContainer),
          Text(
            texto,
            style: tema.textTheme.labelMedium?.copyWith(
              color: esquema.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
