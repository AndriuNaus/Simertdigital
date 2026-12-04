import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Foto de evidencia tomada con la cámara.
class FotoEvidencia {
  const FotoEvidencia({required this.bytes, required this.nombreArchivo});

  final Uint8List bytes;
  final String nombreArchivo;
}

/// Puerto de cámara para la evidencia de infracciones.
abstract interface class SelectorFoto {
  Future<FotoEvidencia?> tomarFoto();
}

class SelectorFotoCamara implements SelectorFoto {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<FotoEvidencia?> tomarFoto() async {
    // JPEG reducido para quedar muy por debajo del máximo de 5 MB.
    final XFile? foto = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (foto == null) {
      return null;
    }
    return FotoEvidencia(
      bytes: await foto.readAsBytes(),
      nombreArchivo: foto.name,
    );
  }
}
