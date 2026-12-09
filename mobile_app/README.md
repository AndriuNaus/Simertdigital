# simert_movil — App móvil SIMERT Digital

App Flutter del conductor y del controlador municipal de Loja, conectada a la
API REST de `docs/openapi.yaml` (contrato v1.1.0).

```bash
flutter pub get
flutter run --dart-define=SIMERT_API_URL=http://10.0.2.2:8000/v1
flutter analyze
flutter test
```

Estructura:

- `lib/datos/api/`: `SimertApi` (Dio), sobre de errores y URL base configurable.
- `lib/modelos/`: espejo de los esquemas del contrato (dinero en centavos, fechas UTC).
- `lib/estado/proveedores.dart`: proveedores de Riverpod (sesión, billetera, parqueo…).
- `lib/servicios/`: NFC (`nfc_manager`), GPS (`geolocator`), cámara y almacén del token.
- `lib/pantallas/`: `auth/`, `conductor/` y `controlador/`, una pantalla por archivo.

El mapa de pantallas del PDF a archivos y endpoints está en el
[`README.md`](../README.md) de la raíz.
