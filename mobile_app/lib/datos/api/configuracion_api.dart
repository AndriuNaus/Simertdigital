import 'package:flutter/foundation.dart';

/// URL base de la API configurable en compilación:
///
/// ```bash
/// flutter run --dart-define=SIMERT_API_URL=http://192.168.1.20:8000/v1
/// ```
///
/// Sin la variable se usa el backend local de `docker compose`
/// (`servers[0]` de `docs/openapi.yaml`). El emulador de Android llega a la
/// máquina anfitriona por `10.0.2.2`.
String urlBaseApi() {
  const String configurada = String.fromEnvironment('SIMERT_API_URL');
  if (configurada.isNotEmpty) {
    return configurada;
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000/v1';
  }
  return 'http://localhost:8000/v1';
}
