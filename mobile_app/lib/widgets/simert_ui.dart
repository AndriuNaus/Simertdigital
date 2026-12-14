import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tema/tema_app.dart';

/// Piezas visuales del diseño "SIMERT Digital – Pantallas de la app":
/// cabecera roja con franja amarilla, tarjetas blancas, botones amarillo y
/// negro, placa, mapa de zona, anillo de tiempo y pulso NFC.
///
/// Todos los colores salen de [SimertMarca] o del `ColorScheme`.

// ------------------------------------------------------------------ Cabecera

/// Cabecera de color (rojo por defecto) con la franja amarilla inferior.
///
/// Dibuja bajo la barra de estado (edge-to-edge), así que suma el padding
/// superior del sistema.
class CabeceraSimert extends StatelessWidget {
  const CabeceraSimert({
    super.key,
    this.titulo,
    this.supertitulo,
    this.subtitulo,
    this.alVolver,
    this.iconoVolver = Icons.chevron_left,
    this.acciones = const <Widget>[],
    this.debajo,
    this.color,
    this.conFranja = true,
    this.tituloGrande = false,
    this.relleno = const EdgeInsets.fromLTRB(20, 12, 20, 20),
  });

  final String? titulo;

  /// Texto pequeño en mayúsculas sobre el título ("SIMERT DIGITAL · LOJA").
  final String? supertitulo;
  final String? subtitulo;
  final VoidCallback? alVolver;
  final IconData iconoVolver;
  final List<Widget> acciones;

  /// Contenido extra dentro del bloque de color (saldo, contadores…).
  final Widget? debajo;
  final Color? color;
  final bool conFranja;
  final bool tituloGrande;
  final EdgeInsets relleno;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Color fondo = color ?? marca.cabecera;
    final double arriba = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: BoxDecoration(
          color: fondo,
          border: conFranja
              ? Border(bottom: BorderSide(color: marca.franja, width: 5))
              : null,
        ),
        padding: relleno.copyWith(top: relleno.top + arriba),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                if (alVolver != null) ...<Widget>[
                  IconButton(
                    tooltip: iconoVolver == Icons.close
                        ? MaterialLocalizations.of(context).closeButtonTooltip
                        : MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: alVolver,
                    visualDensity: VisualDensity.compact,
                    color: marca.sobreCabecera,
                    icon: Icon(iconoVolver, size: 30),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (supertitulo != null)
                        Text(
                          supertitulo!,
                          style: tema.textTheme.labelMedium?.copyWith(
                            color: marca.sobreCabecera,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                      if (titulo != null)
                        Text(
                          titulo!,
                          style:
                              (tituloGrande
                                      ? tema.textTheme.headlineMedium
                                      : tema.textTheme.titleLarge)
                                  ?.copyWith(color: marca.sobreCabecera),
                        ),
                      if (subtitulo != null)
                        Text(
                          subtitulo!,
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: marca.sobreCabeceraSuave,
                          ),
                        ),
                    ],
                  ),
                ),
                ...acciones,
              ],
            ),
            if (debajo != null) ...<Widget>[
              const SizedBox(height: 16),
              debajo!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Botón cuadrado translúcido para la cabecera (campana, "+", cuenta).
class BotonCabecera extends StatelessWidget {
  const BotonCabecera({
    super.key,
    required this.icono,
    required this.tooltip,
    required this.alPresionar,
  });

  final IconData icono;
  final String tooltip;
  final VoidCallback alPresionar;

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: marca.sobreCabecera.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: alPresionar,
          child: SizedBox.square(
            dimension: 46,
            child: Icon(icono, color: marca.sobreCabecera),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------- Lienzo

/// Cuerpo estándar de las pantallas: cabecera, contenido desplazable y, si
/// hay, botones al pie.
///
/// Con poca altura (horizontal o letra al 200 %) todo pasa a un solo
/// desplazamiento para no desbordar.
class LienzoSimert extends StatelessWidget {
  const LienzoSimert({
    super.key,
    this.cabecera,
    required this.children,
    this.pie,
    this.alRefrescar,
    this.anchoMaximo = 560,
    this.relleno = const EdgeInsets.fromLTRB(16, 18, 16, 24),
    this.cabeceraFija = true,
    this.respetarInferior = true,
  });

  final Widget? cabecera;
  final List<Widget> children;

  /// Botones del pie (se separan 10 px entre sí).
  final List<Widget>? pie;
  final Future<void> Function()? alRefrescar;
  final double anchoMaximo;
  final EdgeInsets relleno;

  /// `false` en las pestañas: la cabecera se desplaza con el contenido.
  final bool cabeceraFija;

  /// Suma el margen inferior del sistema (rutas sin barra de navegación).
  final bool respetarInferior;

  Widget _limitar(Widget hijo) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: anchoMaximo),
      child: hijo,
    ),
  );

  Widget? _pie(BuildContext context) {
    final List<Widget>? botones = pie;
    if (botones == null || botones.isEmpty) {
      return null;
    }
    return _limitar(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < botones.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            botones[i],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double abajo = respetarInferior
        ? MediaQuery.paddingOf(context).bottom
        : 0;
    return LayoutBuilder(
      builder: (context, restricciones) {
        final bool compacto = restricciones.maxHeight < 560;
        final Widget contenido = Padding(
          padding: relleno,
          child: _limitar(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        );
        final Widget? pieWidget = _pie(context);

        Widget envolver(Widget lista) => alRefrescar == null
            ? lista
            : RefreshIndicator(onRefresh: alRefrescar!, child: lista);

        if (compacto || !cabeceraFija) {
          return envolver(
            ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: <Widget>[
                ?cabecera,
                contenido,
                if (pieWidget != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + abajo),
                    child: pieWidget,
                  ),
              ],
            ),
          );
        }
        return Column(
          children: <Widget>[
            ?cabecera,
            Expanded(
              child: envolver(
                ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: <Widget>[contenido],
                ),
              ),
            ),
            if (pieWidget != null)
              Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + abajo),
                child: pieWidget,
              ),
          ],
        );
      },
    );
  }
}

/// Ruta completa con [LienzoSimert] dentro de un `Scaffold`.
class PantallaSimert extends StatelessWidget {
  const PantallaSimert({
    super.key,
    required this.cabecera,
    required this.children,
    this.pie,
    this.alRefrescar,
    this.anchoMaximo = 560,
    this.fondo,
  });

  final Widget cabecera;
  final List<Widget> children;
  final List<Widget>? pie;
  final Future<void> Function()? alRefrescar;
  final double anchoMaximo;
  final Color? fondo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fondo,
      body: LienzoSimert(
        cabecera: cabecera,
        pie: pie,
        alRefrescar: alRefrescar,
        anchoMaximo: anchoMaximo,
        children: children,
      ),
    );
  }
}

// ------------------------------------------------------------------ Tarjetas

/// Tarjeta blanca redondeada del diseño.
class TarjetaSimert extends StatelessWidget {
  const TarjetaSimert({
    super.key,
    required this.child,
    this.relleno = const EdgeInsets.all(16),
    this.destacada = false,
    this.color,
    this.colorBorde,
    this.alTocar,
  });

  final Widget child;
  final EdgeInsets relleno;

  /// Borde rojo de 2 px (vehículo principal, duración elegida).
  final bool destacada;
  final Color? color;
  final Color? colorBorde;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    final BorderRadius radio = BorderRadius.circular(18);
    return Material(
      color: color ?? marca.tarjeta,
      shape: RoundedRectangleBorder(
        borderRadius: radio,
        side: BorderSide(
          color: colorBorde ?? (destacada ? marca.rojo : marca.borde),
          width: destacada ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(padding: relleno, child: child),
      ),
    );
  }
}

/// Caja gris con etiqueta pequeña y valor en negrita ("Vehículo / LBC-1234").
class DatoCaja extends StatelessWidget {
  const DatoCaja({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.sinFondo = false,
  });

  final String etiqueta;
  final String valor;
  final bool sinFondo;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Widget contenido = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          etiqueta,
          style: tema.textTheme.labelMedium?.copyWith(color: marca.textoSuave),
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
    if (sinFondo) {
      return contenido;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: marca.tarjetaSuave,
        borderRadius: BorderRadius.circular(12),
      ),
      child: contenido,
    );
  }
}

/// Fila "Etiqueta ........ valor" (Vence a las / Saldo actual / Total).
class FilaValor extends StatelessWidget {
  const FilaValor({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.destacado = false,
    this.claveValor,
  });

  final String etiqueta;
  final String valor;
  final bool destacado;
  final Key? claveValor;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Expanded(
            child: Text(
              etiqueta,
              style: destacado
                  ? tema.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    )
                  : tema.textTheme.bodyMedium?.copyWith(
                      color: marca.textoSuave,
                    ),
            ),
          ),
          Text(
            valor,
            key: claveValor,
            style: destacado
                ? tema.textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? tema.colorScheme.primary
                        : marca.rojo,
                  )
                : tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Título de sección con acción opcional ("Historial · Ver todo").
class TituloSeccion extends StatelessWidget {
  const TituloSeccion({
    super.key,
    required this.titulo,
    this.accion,
    this.alAccion,
    this.mayusculas = false,
  });

  final String titulo;
  final String? accion;
  final VoidCallback? alAccion;

  /// Estilo "OTROS MOTIVOS DE RECHAZO".
  final bool mayusculas;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              mayusculas ? titulo.toUpperCase() : titulo,
              style: mayusculas
                  ? tema.textTheme.labelMedium?.copyWith(
                      color: marca.textoSuave,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    )
                  : tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
            ),
          ),
          if (accion != null)
            TextButton(
              onPressed: alAccion,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 36),
              ),
              child: Text(accion!),
            ),
        ],
      ),
    );
  }
}

/// Aviso amarillo con ícono ("Activa el NFC…", "¿Se despegó tu sticker?").
class AvisoSimert extends StatelessWidget {
  const AvisoSimert({
    super.key,
    required this.icono,
    required this.child,
    this.conBorde = false,
  });

  final IconData icono;
  final Widget child;
  final bool conBorde;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: marca.aviso,
        borderRadius: BorderRadius.circular(16),
        border: conBorde ? Border.all(color: marca.bordeAviso) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icono, color: marca.sobreAviso, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: DefaultTextStyle.merge(
              style: tema.textTheme.bodyMedium?.copyWith(
                color: marca.sobreAviso,
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ícono dentro de un cuadrado redondeado rosado (auto, ubicación…).
class IconoCuadrado extends StatelessWidget {
  const IconoCuadrado({
    super.key,
    required this.icono,
    this.tamano = 48,
    this.fondo,
    this.color,
    this.circular = false,
  });

  final IconData icono;
  final double tamano;
  final Color? fondo;
  final Color? color;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: fondo ?? marca.rosa,
        borderRadius: circular ? null : BorderRadius.circular(tamano * 0.28),
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: Icon(icono, color: color ?? marca.sobreRosa, size: tamano * 0.5),
    );
  }
}

/// Placa del vehículo con marco, como en el resultado de verificación.
class PlacaVehiculo extends StatelessWidget {
  const PlacaVehiculo({super.key, required this.placa, this.grande = true});

  final String placa;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: grande ? 18 : 10,
        vertical: grande ? 6 : 2,
      ),
      decoration: BoxDecoration(
        color: context.marca.tarjeta,
        border: Border.all(
          color: tema.colorScheme.onSurface,
          width: grande ? 2.5 : 1.5,
        ),
        borderRadius: BorderRadius.circular(grande ? 10 : 6),
      ),
      child: Text(
        placa,
        maxLines: 1,
        style: (grande ? tema.textTheme.headlineMedium : tema.textTheme.titleSmall)
            ?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: grande ? 3 : 1.5,
            ),
      ),
    );
  }
}

/// Bandera del Municipio usada junto a "MUNICIPIO DE LOJA".
class BanderaLoja extends StatelessWidget {
  const BanderaLoja({super.key});

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    return Container(
      width: 36,
      height: 24,
      decoration: BoxDecoration(
        border: Border.all(color: marca.sobreCabecera, width: 2),
        borderRadius: BorderRadius.circular(5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          Expanded(child: ColoredBox(color: marca.amarillo)),
          Expanded(child: ColoredBox(color: marca.cabeceraOscura)),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- Botones

/// Estilos de botón adicionales del diseño (el rojo es el del tema).
abstract final class EstilosBoton {
  static ButtonStyle amarillo(BuildContext context) {
    final SimertMarca marca = context.marca;
    return FilledButton.styleFrom(
      backgroundColor: marca.amarillo,
      foregroundColor: marca.sobreAmarillo,
    );
  }

  static ButtonStyle negro(BuildContext context) {
    final SimertMarca marca = context.marca;
    return FilledButton.styleFrom(
      backgroundColor: marca.negro,
      foregroundColor: marca.sobreNegro,
    );
  }

  static ButtonStyle blanco(BuildContext context) {
    final SimertMarca marca = context.marca;
    return OutlinedButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      backgroundColor: marca.tarjeta,
      side: BorderSide(color: marca.borde, width: 1.2),
    );
  }

  /// Botón pequeño (Recargar dentro de la tarjeta de saldo).
  static ButtonStyle compactoNegro(BuildContext context) {
    final SimertMarca marca = context.marca;
    return FilledButton.styleFrom(
      backgroundColor: marca.negro,
      foregroundColor: marca.sobreNegro,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      textStyle: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

/// Indicador pequeño para botones en curso.
class CargandoBoton extends StatelessWidget {
  const CargandoBoton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.4,
        color: color ?? context.marca.sobreRojo,
      ),
    );
  }
}

// ------------------------------------------------------------ Pasos / checks

enum EstadoPaso { ok, alerta, error, cargando, pendiente }

/// Fila de verificación ("Ubicación verificada", "Leyendo sticker…").
class FilaPaso extends StatelessWidget {
  const FilaPaso({
    super.key,
    required this.estado,
    required this.titulo,
    this.detalle,
  });

  final EstadoPaso estado;
  final String titulo;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final Widget icono = switch (estado) {
      EstadoPaso.ok => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: marca.verde, shape: BoxShape.circle),
        child: Icon(Icons.check, size: 18, color: marca.sobreVerde),
      ),
      EstadoPaso.cargando => SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          color: marca.amarillo,
          backgroundColor: marca.borde,
        ),
      ),
      EstadoPaso.pendiente => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: marca.amarillo, width: 3),
        ),
      ),
      EstadoPaso.alerta => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: marca.amarillo, shape: BoxShape.circle),
        child: Icon(Icons.priority_high, size: 18, color: marca.sobreAmarillo),
      ),
      EstadoPaso.error => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: marca.rojo, shape: BoxShape.circle),
        child: Icon(Icons.close, size: 18, color: marca.sobreRojo),
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          icono,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  titulo,
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detalle != null)
                  Text(
                    detalle!,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: marca.textoSuave,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Pulso NFC

/// Círculo amarillo con ondas concéntricas (pantallas 2, 4 y 10).
///
/// Solo se anima mientras [animar] es `true` (una lectura en curso), para
/// no dejar animaciones infinitas en reposo.
class PulsoSimert extends StatefulWidget {
  const PulsoSimert({
    super.key,
    required this.icono,
    this.tamano = 240,
    this.animar = false,
    this.colorCentro,
    this.colorIcono,
    this.colorOnda,
    this.bordePunteado = false,
  });

  final IconData icono;
  final double tamano;
  final bool animar;
  final Color? colorCentro;
  final Color? colorIcono;
  final Color? colorOnda;

  /// Estilo de "Vincular vehículo": círculo claro con borde punteado.
  final bool bordePunteado;

  @override
  State<PulsoSimert> createState() => _PulsoSimertState();
}

class _PulsoSimertState extends State<PulsoSimert>
    with SingleTickerProviderStateMixin {
  late final AnimationController _control = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animar) {
      _control.repeat();
    }
  }

  @override
  void didUpdateWidget(PulsoSimert anterior) {
    super.didUpdateWidget(anterior);
    if (widget.animar && !_control.isAnimating) {
      _control.repeat();
    } else if (!widget.animar && _control.isAnimating) {
      _control
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    final Color centro = widget.colorCentro ?? marca.amarillo;
    final Color onda = widget.colorOnda ?? marca.amarillo;
    final Color icono = widget.colorIcono ?? marca.cabecera;
    return SizedBox.square(
      dimension: widget.tamano,
      child: AnimatedBuilder(
        animation: _control,
        builder: (context, _) => CustomPaint(
          painter: _PintorPulso(
            fase: _control.value,
            onda: onda,
            centro: centro,
            punteado: widget.bordePunteado,
          ),
          child: Center(
            child: Icon(widget.icono, size: widget.tamano * 0.26, color: icono),
          ),
        ),
      ),
    );
  }
}

class _PintorPulso extends CustomPainter {
  _PintorPulso({
    required this.fase,
    required this.onda,
    required this.centro,
    required this.punteado,
  });

  final double fase;
  final Color onda;
  final Color centro;
  final bool punteado;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.shortestSide / 2;
    if (punteado) {
      canvas.drawCircle(c, r * 0.98, Paint()..color = centro.withValues(alpha: 0.16));
      final Path borde = Path()
        ..addOval(Rect.fromCircle(center: c, radius: r * 0.98));
      canvas.drawPath(
        _punteado(borde, 7, 6),
        Paint()
          ..color = centro
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      return;
    }
    // Dos ondas fijas y, si anima, una tercera que se expande.
    canvas.drawCircle(c, r, Paint()..color = onda.withValues(alpha: 0.10));
    canvas.drawCircle(c, r * 0.80, Paint()..color = onda.withValues(alpha: 0.18));
    if (fase > 0) {
      final double radio = r * (0.62 + 0.38 * fase);
      canvas.drawCircle(
        c,
        radio,
        Paint()..color = onda.withValues(alpha: 0.30 * (1 - fase)),
      );
    }
    canvas.drawCircle(c, r * 0.62, Paint()..color = centro);
  }

  @override
  bool shouldRepaint(_PintorPulso anterior) =>
      anterior.fase != fase ||
      anterior.onda != onda ||
      anterior.centro != centro;
}

/// Convierte un trazo en segmentos punteados.
Path _punteado(Path origen, double trazo, double hueco) {
  final Path destino = Path();
  for (final metrica in origen.computeMetrics()) {
    double distancia = 0;
    while (distancia < metrica.length) {
      final double fin = math.min(distancia + trazo, metrica.length);
      destino.addPath(metrica.extractPath(distancia, fin), Offset.zero);
      distancia = fin + hueco;
    }
  }
  return destino;
}

// -------------------------------------------------------------- Anillo tiempo

/// Anillo amarillo de "Mi parqueo" con el contenido en el centro.
class AnilloTiempo extends StatelessWidget {
  const AnilloTiempo({
    super.key,
    required this.avance,
    required this.child,
    this.tamano = 240,
    this.color,
  });

  /// Fracción restante (0–1).
  final double avance;
  final Widget child;
  final double tamano;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final SimertMarca marca = context.marca;
    return SizedBox.square(
      dimension: tamano,
      child: CustomPaint(
        painter: _PintorAnillo(
          avance: avance.clamp(0.0, 1.0),
          pista: marca.borde,
          color: color ?? marca.amarillo,
        ),
        child: Center(
          child: Padding(padding: const EdgeInsets.all(28), child: child),
        ),
      ),
    );
  }
}

class _PintorAnillo extends CustomPainter {
  _PintorAnillo({
    required this.avance,
    required this.pista,
    required this.color,
  });

  final double avance;
  final Color pista;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const double grosor = 16;
    final Rect rect = (Offset.zero & size).deflate(grosor / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = pista
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor,
    );
    if (avance > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * avance,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = grosor,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorAnillo anterior) =>
      anterior.avance != avance ||
      anterior.color != color ||
      anterior.pista != pista;
}

// ----------------------------------------------------------------- Mini mapa

/// Mapa esquemático de la zona tarifada (pantallas 3 y 7).
///
/// Es una ilustración, no cartografía: cuadras, la geocerca punteada y la
/// posición del teléfono dentro o fuera de ella.
class MapaZonaSimert extends StatelessWidget {
  const MapaZonaSimert({
    super.key,
    required this.dentro,
    this.etiqueta,
    this.alto = 170,
  });

  final bool dentro;

  /// Píldora roja sobre la geocerca ("Zona A · Centro").
  final String? etiqueta;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return SizedBox(
      height: alto,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _PintorMapa(
                dentro: dentro,
                fondo: marca.mapaFondo,
                calle: marca.mapaCalle,
                zona: marca.mapaZona,
                punto: dentro ? marca.verde : tema.colorScheme.onSurface,
                halo: dentro ? marca.textoSuave : marca.mapaZona,
                centroPunto: marca.tarjeta,
              ),
            ),
          ),
          if (etiqueta != null)
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: marca.rojo,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  etiqueta!,
                  style: tema.textTheme.labelMedium?.copyWith(
                    color: marca.sobreRojo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PintorMapa extends CustomPainter {
  _PintorMapa({
    required this.dentro,
    required this.fondo,
    required this.calle,
    required this.zona,
    required this.punto,
    required this.halo,
    required this.centroPunto,
  });

  final bool dentro;
  final Color fondo;
  final Color calle;
  final Color zona;
  final Color punto;
  final Color halo;
  final Color centroPunto;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = fondo);
    final Paint pCalle = Paint()..color = calle;
    // Calles horizontales y verticales.
    for (final double y in <double>[0.22, 0.58, 0.92]) {
      canvas.drawRect(Rect.fromLTWH(0, h * y - 5, w, 10), pCalle);
    }
    for (final double x in <double>[0.14, 0.40, 0.66, 0.92]) {
      canvas.drawRect(Rect.fromLTWH(w * x - 5, 0, 10, h), pCalle);
    }
    // Geocerca ligeramente girada, como un polígono real.
    final Path geocerca = Path()
      ..moveTo(w * 0.06, h * 0.20)
      ..lineTo(w * 0.64, h * 0.12)
      ..lineTo(w * 0.70, h * 0.80)
      ..lineTo(w * 0.10, h * 0.90)
      ..close();
    canvas.drawPath(geocerca, Paint()..color = zona.withValues(alpha: 0.20));
    canvas.drawPath(
      _punteado(geocerca, 8, 5),
      Paint()
        ..color = zona
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final Offset posicion = dentro
        ? Offset(w * 0.40, h * 0.50)
        : Offset(w * 0.86, h * 0.42);
    canvas.drawCircle(
      posicion,
      20,
      Paint()..color = halo.withValues(alpha: 0.30),
    );
    canvas.drawCircle(posicion, 9, Paint()..color = centroPunto);
    canvas.drawCircle(posicion, 6.5, Paint()..color = punto);
  }

  @override
  bool shouldRepaint(_PintorMapa anterior) =>
      anterior.dentro != dentro ||
      anterior.fondo != fondo ||
      anterior.zona != zona ||
      anterior.punto != punto;
}

// ------------------------------------------------------------- Segmentos

/// Interruptor de dos o más opciones con fondo gris y la elegida en blanco
/// ("Conductor | Controlador", "Código del sticker | Placa").
class InterruptorSegmentos<T> extends StatelessWidget {
  const InterruptorSegmentos({
    super.key,
    required this.opciones,
    required this.seleccion,
    required this.alCambiar,
  });

  final List<({T valor, String etiqueta})> opciones;
  final T seleccion;
  final ValueChanged<T> alCambiar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    final bool oscuro = tema.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: marca.tarjetaSuave,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: marca.borde),
      ),
      child: Row(
        children: <Widget>[
          for (final ({T valor, String etiqueta}) opcion in opciones)
            Expanded(
              child: Semantics(
                button: true,
                selected: opcion.valor == seleccion,
                child: Material(
                  color: opcion.valor == seleccion
                      ? marca.tarjeta
                      : marca.tarjeta.withValues(alpha: 0),
                  elevation: opcion.valor == seleccion ? 1 : 0,
                  shadowColor: marca.borde,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => alCambiar(opcion.valor),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      child: Text(
                        opcion.etiqueta,
                        textAlign: TextAlign.center,
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: opcion.valor == seleccion
                              ? (oscuro ? tema.colorScheme.primary : marca.rojo)
                              : marca.textoSuave,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Etiqueta en negrita sobre un campo de texto ("Placa del vehículo").
class EtiquetaCampo extends StatelessWidget {
  const EtiquetaCampo(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 4),
      child: Text(
        texto,
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Vibración corta de confirmación (lectura NFC, alerta de vencimiento).
/// Ignora plataformas sin háptica.
Future<void> vibrar({bool fuerte = false}) async {
  try {
    await (fuerte ? HapticFeedback.heavyImpact() : HapticFeedback.mediumImpact());
  } on Object {
    // Sin háptica disponible (web, escritorio o pruebas).
  }
}
