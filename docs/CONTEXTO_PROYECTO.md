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
  - Los montos monetarios se almacenan como enteros en centavos (`BIGINT`/`INTEGER`, ver `docs/MODELO_DATOS.md`), nunca `FLOAT` ni `NUMERIC` con decimales.
  - **Tema (GPE S6):** semilla `#004B87`; `construirTema(Brightness)` produce claro/oscuro; `SimertEstadoColors` expone pares fondo/texto por estado con contraste WCAG AA/AAA; el modo se controla con `ValueNotifier<ThemeMode>` (`system` por defecto).
  - **Breakpoints UI:** 600 dp para `NavigationBar` ↔ `NavigationRail`, 480 dp para `Column` ↔ `Row` en la sesión del conductor y 840 dp para maestro-detalle en fiscalización. Las pantallas no usan `Colors.*` ni `Color(0x...)`; todo color viene de `ColorScheme` o de la extensión semántica.
- **Contrato y modelo de datos (2026-12-03):**
  - `docs/openapi.yaml` es la fuente única de verdad: 27 rutas bajo `/v1` (v1.2.0), sobre de error `{error:{codigo,mensaje,detalle,trace_id}}`, `Idempotency-Key` obligatoria en inicio/fin de parqueo y acreditación.
  - Identificadores en `snake_case` español. Las tablas `topup_orders` y `bank_receipts` citadas antes quedan normalizadas como `ordenes_recarga` y `comprobantes_bancarios` (`docs/MODELO_DATOS.md`).
  - **Cobro por bloques:** el bloque mínimo cuesta siempre 25 centavos; dura 30 min en Zona A y 60 min en Zona B. Al iniciar se reserva el costo máximo (A: 100 ¢, B: 75 ¢) y al finalizar se cobran los bloques usados y se reembolsa el excedente. Evita fracciones de centavo y saldo negativo.
  - **Estados:** la sesión persiste `ACTIVA`/`FINALIZADA`/`EXPIRADA`; el estado fiscal (`ACTIVO`, `EN_GRACIA`, `VENCIDO`, `SIN_SESION`) es derivado y se calcula con el reloj del servidor.
  - **Geocerca:** `ST_DWithin(tramo.geom::geography, punto, 15)`; la geocerca poligonal se genera con `ST_Buffer(..., 15)` desde el eje del tramo.
  - **Esquema (16 tablas):** `usuarios`, `vehiculos`, `nfc_tags`, `recuperaciones_contrasena`, `billeteras`, `movimientos_billetera`, `ordenes_recarga`, `comprobantes_bancarios`, `zonas`, `tramos`, `sesiones_parqueo`, `infracciones`, `turnos_controlador`, `verificaciones`, `claves_idempotencia` y `auditoria`.
  - **Pantallas de diseño:** el PDF "SIMERT Digital – Pantallas de la app" es solo referencia visual; ante conflicto mandan `AGENTS.md` y `docs/`.

## 3. Registro de Avances y Decisiones (Actualizar en cada sesión)
- **[2026-11-28] TS-01 Completado:** Pipeline KDD finalizado con 3,157 registros y 86 features.
- **[2026-11-30] TS-02 En Progreso:** Especificación SRS GA-2.1 redactada; pendiente generar `docs/openapi.yaml` y diagrama C4 para cerrar `TS-02`.
- **[2026-11-30] TS-04 En Progreso (GPE S6):** app Flutter en `mobile_app/` con tema M3 seed `#004B87`, `construirTema(Brightness)`, `ThemeExtension<SimertEstadoColors>` (contraste verificado en `test/tema_contraste_test.dart`), selector Sistema/Claro/Oscuro y pantallas responsivas Principal (600 dp), Conductor (480 dp) y Controlador (840 dp). `flutter analyze` limpio y 27 pruebas en verde. Backend y base de datos sin cambios.
- **[2026-12-03] TS-02 Completado — paquete documental del Sprint 1:** se crearon `docs/openapi.yaml`, `docs/MODELO_DATOS.md`, `docs/CONVENCIONES.md` y `docs/ARQUITECTURA.md`, y se amplió `docs/SRS_GA-2.1.md` con criterios de aceptación, estados y trazabilidad. Se fijó el modelo de cobro por bloques de 25 ¢ (A: 30 min, B: 60 min, reserva del máximo y reembolso). Se reordenó el tablero: TS-05 (Docker/monorepo) pasa antes de TS-03 y TS-17/TS-18 se mueven después de TS-06. Sin cambios en `mobile_app/`.
- **[2026-12-03] Contrato v1.1.0 — rutas que pedían las pantallas de la app:** se añadieron `POST /auth/registro`, `POST /auth/recuperacion`, `POST /auth/recuperacion/confirmar`, `GET /fiscalizacion/resumen`, `GET /fiscalizacion/verificaciones`, `GET /fiscalizacion/infracciones` y `POST /fiscalizacion/infracciones/{id}/evidencia`; `codigo_impreso` en el sticker (vinculación y búsqueda manual) y `precision_m` opcional al iniciar parqueo. Tablas nuevas: `recuperaciones_contrasena`, `turnos_controlador`, `verificaciones` (el esquema pasa de 13 a 16 tablas). Decisiones: el PDF de pantallas es solo referencia visual y ante conflicto mandan `AGENTS.md` y los documentos; por eso **no** se añadió "extender tiempo" (la reserva ya cubre el máximo de la Ordenanza), el conductor **no** reescanea el NFC al parquear y la revocación del sticker sigue siendo solo de administración. Umbral `GPS_IMPRECISO` = 15 m (igual al margen de geocerca), pendiente de ajuste en TS-15.
- **[2026-12-03] TS-05 En Progreso — entorno local con Docker Compose:** servicios `db` (PostgreSQL 16 + PostGIS 3.4), `backend` (FastAPI, imagen `python:3.11-slim`, `uvicorn app.main:app`, rutas bajo `/v1`) y `worker` (`python -m worker_pagos.main`). `backend` espera el healthcheck de `db` y `worker` el de `backend`. `GET /v1/health` responde `degradado` con `base_datos: error` si PostGIS no responde. Credenciales solo en `.env` (ignorado por git). Las migraciones siguen en TS-03.
- **[2026-12-03] Evidencia pendiente:** TS-01 está marcado Completado, pero `analytics_kdd/` no existe en el repositorio; debe subirse el notebook antes de cerrar el Sprint 1.
- **[2026-12-04] TS-03 Completado — migraciones:** `database/migrations/0001`–`0009` crean las 16 tablas; son idempotentes y el servicio `migraciones` del compose las aplica en cada arranque. Los 11 tramos de la semilla son **provisionales** (eje recto de ~100 m por cuadra y 10 cajones) hasta tener el trazado real y la capacidad del dataset KDD.
- **[2026-12-04] TS-06 y TS-10 Completado — API REST (contrato v1.2.0):** `backend/` implementa las 27 rutas con capas `api → services → repositories → domain`, JWT (access 15 min, refresh 7 días) y Argon2id. Decisiones tomadas al implementar:
  - **Contrato v1.2.0:** se agregó `GET /evidencias/{infraccion_id}`, que entrega la foto con firma HMAC-SHA256 de 15 min (la `evidencia_url` del contrato no tenía ruta), `409 CONFLICTO` en `POST /billetera/recargas` si ya hay una orden pendiente vigente y `404` en `POST /fiscalizacion/infracciones` si la sesión no existe.
  - **Revocar refresh tokens** al restablecer la contraseña sin tabla nueva: se rechaza todo refresh con `iat` anterior a `usuarios.actualizado_en`.
  - **Sticker revocado:** su `uid` no se puede volver a vincular (ADR-0007); el vehículo sí queda libre para un sticker nuevo.
  - **Infracción:** solo sobre una sesión `ACTIVA` en estado `VENCIDO` con 16 o más minutos excedidos (minutos iniciados desde `vence_en`); una sola no anulada por sesión.
  - **Acreditación:** cuenta la fecha del correo (`recibido_en`) para decidir si la orden expiró. Una orden ya pagada o anulada responde `ORDEN_NO_ENCONTRADA`. Los dominios de remitente por banco son configurables (`REMITENTES_AUTORIZADOS`); los valores por defecto (`bancodeloja.fin.ec`, `pichincha.com`, `bancoguayaquil.com`) deben confirmarse con correos reales en TS-18.
  - **Transacciones:** las mutaciones con dinero usan `SERIALIZABLE` + `FOR UPDATE` y se reintentan ante conflictos de serialización. Probado con 10 inicios de parqueo y 8 acreditaciones concurrentes: una sola sesión y un solo abono.
  - **Correo de recuperación:** SMTP opcional por `.env`; sin él, en desarrollo el enlace solo se escribe en el log.
  - **Límite de peticiones** de `/auth` en memoria (un solo proceso); con varias réplicas habría que moverlo a un almacén compartido.
  - Roles `CONTROLADOR`, `ADMIN`, `SERVICIO` y turnos se crean con `python -m app.scripts.administracion`.

