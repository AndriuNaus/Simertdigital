import 'package:flutter/material.dart';

import '../../modelos/fiscalizacion.dart';
import '../../tema/tema_app.dart';
import '../../widgets/simert_ui.dart';
import 'formulario_boleta.dart';

/// Boleta por no registrar la ocupación (Res. 33-A-2025, Art. 15) para una
/// placa que no está en SIMERT Digital: `POST /fiscalizacion/infracciones`
/// con `motivo = SIN_REGISTRO` y solo la placa.
///
/// Devuelve `true` al cerrar si el controlador pidió verificar el siguiente.
class PantallaBoletaSinRegistro extends StatelessWidget {
  const PantallaBoletaSinRegistro({super.key, required this.placa});

  final String placa;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    final SimertMarca marca = context.marca;
    return Scaffold(
      body: LienzoSimert(
        cabecera: CabeceraSimert(
          titulo: 'Boleta por no registro',
          color: marca.cabeceraControlador,
          alVolver: () => Navigator.of(context).maybePop(),
        ),
        children: <Widget>[
          TarjetaSimert(
            relleno: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: FittedBox(child: PlacaVehiculo(placa: placa)),
                ),
                const SizedBox(height: 12),
                Text(
                  'Vehículo sin ocupación registrada. El monto lo fija el '
                  'servidor y el propietario tiene 10 días hábiles para pagar '
                  'o impugnar (Art. 15 y 16).',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: marca.textoSuave,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FormularioBoleta(motivo: MotivoInfraccion.sinRegistro, placa: placa),
        ],
      ),
    );
  }
}
