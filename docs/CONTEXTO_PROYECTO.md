# Contexto Técnico y Memoria del Proyecto

## 1. Datos Geográficos y Dominio (Calle 18 de Noviembre, Loja)
- Dataset base de Minería de Datos (`TS-01`): 3,157 registros vehiculares levantados en 11 tramos de la calle 18 de Noviembre (entre Ramón Pinto y Juan José Peña), perteneciente íntegramente a la **Zona A** del SIMERT.
- En PostGIS, cada tramo regulado debe modelarse como geometría lineal o buffer por cuadra (`LineString` + `ST_Buffer` de 15m) con su atributo `capacidad_cajones`, excluyendo garajes, paradas de bus y bordillos rojos/amarillos.

## 2. Decisiones de Arquitectura Activas
- **Stack definido:**
  - `backend/`: Python 3.11+ con FastAPI, Pydantic v2, SQLAlchemy async / GeoAlchemy2.
  - `database/`: PostgreSQL 16 + extensión PostGIS 3.4.
  - `mobile_app/`: Flutter (Dart) con `flutter_riverpod`, `nfc_manager`, `geolocator`, `dio`.
  - `worker_pagos/`: Servicio Python desacoplado que lee correo IMAP/Gmail API y usa salida estructurada JSON para extraer comprobantes bancarios.
- **Reglas de diseño:**
  - Todas las marcas de tiempo en BD se guardan en UTC (`TIMESTAMPTZ`), convirtiendo a `America/Guayaquil` (GMT-5) en la capa de presentación.
  - Los montos monetarios se almacenan como `NUMERIC(10, 2)` o enteros en centavos (`INTEGER`), nunca `FLOAT`.
  - **Tema (GPE S6):** semilla `#004B87`; `construirTema(Brightness)` produce claro/oscuro; `SimertEstadoColors` expone pares fondo/texto por estado con contraste WCAG AA/AAA; el modo se controla con `ValueNotifier<ThemeMode>` (`system` por defecto).
  - **Breakpoints UI:** 600 dp para `NavigationBar` ↔ `NavigationRail`, 480 dp para `Column` ↔ `Row` en la sesión del conductor y 840 dp para maestro-detalle en fiscalización. Las pantallas no usan `Colors.*` ni `Color(0x...)`; todo color viene de `ColorScheme` o de la extensión semántica.

## 3. Registro de Avances y Decisiones (Actualizar en cada sesión)
- **[2026-11-28] TS-01 Completado:** Pipeline KDD finalizado con 3,157 registros y 86 features.
- **[2026-11-30] TS-02 En Progreso:** Especificación SRS GA-2.1 redactada; pendiente generar `docs/openapi.yaml` y diagrama C4 para cerrar `TS-02`.
- **[2026-11-30] TS-04 En Progreso (GPE S6):** app Flutter en `mobile_app/` con tema M3 seed `#004B87`, `construirTema(Brightness)`, `ThemeExtension<SimertEstadoColors>` (contraste verificado en `test/tema_contraste_test.dart`), selector Sistema/Claro/Oscuro y pantallas responsivas Principal (600 dp), Conductor (480 dp) y Controlador (840 dp). `flutter analyze` limpio y 27 pruebas en verde. Backend y base de datos sin cambios.
