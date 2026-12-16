# Tablero Scrum de Producción — SIMERT Digital con NFC (Loja)

> Sincronizado con la Especificación de Requisitos **GA-2.1**, la **Ordenanza
> Municipal 050-2022** y el contrato `docs/openapi.yaml`.
> Última revisión: 16/12/2026 (TS-19: Reglamento SIMERT, Res. 33-A-2025).

## Resumen de Carga y Sprints

- **Total de tareas:** 19 (Completadas: 8 | En Progreso: 4 | Por Hacer: 7)
- **Responsables:** Anderson Bustos (6) · Carlo Carrión (6) · Hector Campoverde (6) · Equipo Completo (1)
- **Ruta crítica:** `TS-02 → TS-05 → TS-03 → TS-06 → TS-17 → TS-18 → TS-14`

## Backlog Técnico (TS-01 a TS-19, en orden de ejecución)

| ID | Sprint | Módulo | Tarea Técnica | Criterio de Aceptación (DoD) | Responsable | IA | Inicio | Fin | Prioridad | Estado |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **TS-01** | Sprint 1: Arquitectura y Datos | Minería de Datos | Limpieza final y pipeline KDD (3,157 reg. 18 de Noviembre) | Notebook `analytics_kdd/proyecto_kdd_simert.ipynb` reproducible y `dataset_preprocesado_ml.csv` con 86 features codificadas (3,157 × 86) y métricas EDA validadas. | Anderson Bustos | Gemini | 25/11/2026 | 28/11/2026 | Alta | **Completado** |
| **TS-02** | Sprint 1: Arquitectura y Datos | Ing. Software / Docs | Especificación SRS GA-2.1, contratos OpenAPI y reglas de negocio | `docs/openapi.yaml` (v1.2.0, 27 rutas; v1.3.0 con 32 rutas desde TS-19) + `docs/MODELO_DATOS.md` (16 tablas; 17 desde TS-19) + C4 en `docs/ARQUITECTURA.md` + SRS con criterios de aceptación, tarifas Zona A ($0.50/h máx. 2h) / Zona B ($0.25/h máx. 3h), gracia 15 min, vinculación única vehículo-NFC y conciliación por correo. | Anderson Bustos | Claude | 25/11/2026 | 04/12/2026 | Alta | **Completado** |
| **TS-05** | Sprint 1: Arquitectura y Datos | Equipo / Git & CI | Configuración monorepo GitHub, ramas y Docker Compose local | Contenedores levantando PostgreSQL+PostGIS y backend base con 1 comando (`docker compose up`); se trabaja sobre `master` con ramas `feat/TS-XX` que se integran por fast-forward. | Carlo Carrión | Codex | 03/12/2026 | 05/12/2026 | Alta | **Completado** |
| **TS-03** | Sprint 1: Arquitectura y Datos | Bases de Datos (PostGIS) | Esquema PostgreSQL + PostGIS (11 tramos Zona A/B, unicidad NFC-Vehículo y recargas) | Migraciones `0001`–`0009` de `docs/MODELO_DATOS.md` ejecutables (16 tablas), índices GIST, `UNIQUE` parcial de NFC activo (uid y código impreso) y sesión activa, `UNIQUE(numero_comprobante)`, exclusión de turnos cruzados y seeds de los 11 tramos. | Carlo Carrión | Codex | 03/12/2026 | 08/12/2026 | Alta | **Completado** |
| **TS-04** | Sprint 1: Arquitectura y Datos | Móvil (Flutter) | Arquitectura Clean/Riverpod y prototipo UI Conductor/Agente (GPE S6: tema claro/oscuro y diseño adaptable) | App Flutter compilando en Android con navegación adaptable (600 dp), 3 pantallas responsivas (480 dp y 840 dp), temas claro/oscuro con `ThemeExtension`, contraste WCAG AA, `flutter analyze` limpio y repositorios conectados al contrato (cliente API, Riverpod y 13 pantallas del PDF conectadas; falta probar contra el backend real). | Hector Campoverde | Claude | 27/11/2026 | 09/12/2026 | Alta | **En Progreso** |
| **TS-06** | Sprint 2: Core NFC y API | Redes / Backend API | API REST de autenticación JWT, billetera, débito atómico e inicio por GPS | Endpoints `/auth/*` (login, registro, recuperación), `POST /billetera/recargas`, `POST /parqueos` (por geocerca GPS sin re-escanear NFC) y `POST /parqueos/{id}/finalizar` con idempotencia, según `docs/openapi.yaml`. | Carlo Carrión | Codex | 04/12/2026 | 04/12/2026 | Alta | **Completado** |
| **TS-07** | Sprint 2: Core NFC y API | Móvil (Flutter) | Módulo nativo NFC para vinculación inicial única y lectura fiscalizadora | Registro único no reasignable del tag NFC vinculado a la placa en < 2s (sin volver a escanear al parquear) y lectura NDEF para controlador. | Hector Campoverde | Claude | 09/12/2026 | 18/12/2026 | Alta | **En Progreso** |
| **TS-08** | Sprint 2: Core NFC y API | Móvil + PostGIS | Validación espacial GPS + Geocerca PostGIS (`ST_Contains`) | Bloqueo de inicio de sesión si el vehículo está fuera de tramo autorizado (margen 15 m). | Hector Campoverde | Claude | 19/12/2026 | 26/12/2026 | Alta | **En Progreso** |
| **TS-17** | Sprint 2: Core NFC y API | Minería / Backend IA | Pipeline IA para extracción y parseo de notificaciones bancarias por correo | Extractor con LLM/Pydantic procesando correos bancarios oficiales: extrae monto, fecha, referencia y código de orden con precisión >= 98%. | Anderson Bustos | Gemini | 19/12/2026 | 27/12/2026 | Alta | Por Hacer |
| **TS-18** | Sprint 2: Core NFC y API | Redes / Backend API | Servicio de conciliación y acreditación automática con filtro anti-fraude | Worker IMAP/Gmail API que valida remitente oficial, verifica unicidad de comprobante en BD y acredita saldo ACID (`0%` doble acreditación). | Carlo Carrión | Codex | 28/12/2026 | 04/01/2027 | Alta | Por Hacer |
| **TS-09** | Sprint 3: Simulación e Integración | Minería de Datos | Generador de datos sintéticos calibrado (flujo vehicular SIMERT) | `analytics_kdd/sintetico.py` genera 50,000 eventos en 365 días con la semilla 42 y 10 pruebas de calibración en verde (duración ±10 %, cola >60 min ±1 punto, perfil horario coseno > 0.98). | Anderson Bustos | Gemini | 05/01/2027 | 11/01/2027 | Media | **Completado** |
| **TS-10** | Sprint 3: Simulación e Integración | Redes / Backend API | Endpoint de fiscalización en tiempo real para agente controlador | Respuesta < 500ms con estado (`Activo`, `En Gracia`, `Vencido`, `Sin Sesión`) y alerta de infracción; búsqueda por NFC, código impreso o placa; registro en `verificaciones`, `GET /fiscalizacion/resumen`, `/verificaciones`, `/infracciones` y foto de evidencia. | Carlo Carrión | Codex | 04/12/2026 | 04/12/2026 | Alta | **Completado** |
| **TS-19** | Sprint 2: Core NFC y API | Backend / Móvil / Docs | Reglamento SIMERT (Resolución 33-A-2025): fracciones, boleta con 3 fotos, plazo y pago de multas, exoneraciones | Contrato v1.3.0 (32 rutas) y 17 tablas; migraciones `0010`–`0011`; tarifas por fracciones de 15/30 min; boleta `SIN_REGISTRO` sin sesión; 3 fotos por boleta; plazo de 10 días hábiles; pago de la multa con saldo; consulta por placa; salvoconducto de discapacidad y vehículo eléctrico; pantalla Multas y boleta guiada en la app; 87 pruebas backend y 10 pruebas nuevas de la app en verde. | Hector Campoverde | Claude | 16/12/2026 | 16/12/2026 | Alta | **Completado** |
| **TS-11** | Sprint 3: Simulación e Integración | Móvil (Flutter) | Flujo completo Controlador: escaneo rápido, alerta sonora y respaldo manual | Verificación fluida de 10 vehículos consecutivos + búsqueda manual por placa/código. | Hector Campoverde | Claude | 12/01/2027 | 20/01/2027 | Alta | **En Progreso** |
| **TS-12** | Sprint 3: Simulación e Integración | Minería de Datos | Modelos predictivos de ocupación (Random Forest / XGBoost) y métricas | Modelo entrenado con F1-Score >= 0.82 exportado para consumo del dashboard. | Anderson Bustos | Gemini | 13/01/2027 | 21/01/2027 | Media | Por Hacer |
| **TS-13** | Sprint 4: Analítica, QA y Defensa | Minería / Frontend | Dashboard analítico de ocupación por tramo y franja horaria | Visualización interactiva (Streamlit/Web) con mapas de calor de la calle 18 de Noviembre. | Anderson Bustos | Gemini | 22/01/2027 | 30/01/2027 | Media | Por Hacer |
| **TS-14** | Sprint 4: Analítica, QA y Defensa | QA / Backend | Pruebas automatizadas de concurrencia, doble acreditación bancaria y pérdida GPS | Suite `pytest`/`k6` pasando 50 peticiones concurrentes: 0% doble débito, 0% doble acreditación bancaria y rechazo de correos falsos. | Carlo Carrión | Codex | 22/01/2027 | 30/01/2027 | Alta | Por Hacer |
| **TS-15** | Sprint 4: Analítica, QA y Defensa | Equipo / Campo | Pruebas de campo reales en Loja (UIDE / Calle 18 de Noviembre) | Bitácora con >= 20 lecturas NFC en parabrisas reales y ajuste fino de umbral GPS. | Equipo Completo | Todos | 04/02/2027 | 09/02/2027 | Alta | Por Hacer |
| **TS-16** | Sprint 4: Analítica, QA y Defensa | Ing. Software / Docs | Informe técnico final, manual de despliegue y presentación tribunal | Documentación consolidada, APK firmada y demo ensayada para sustentación Semana 16. | Anderson Bustos | Gemini | 10/02/2027 | 15/02/2027 | Alta | Por Hacer |

## Dependencias

| Tarea | Depende de | Motivo |
| :--- | :--- | :--- |
| TS-02 | — | Contrato raíz del que se deriva todo. |
| TS-05 | — | Sin entorno común no se puede probar nada. |
| TS-03 | TS-02, TS-05 | El esquema implementa el contrato y necesita la base levantada. |
| TS-04 | TS-02 | Los modelos de la app deben espejar el OpenAPI, no inventarse. |
| TS-06 | TS-02, TS-03, TS-05 | La API necesita contrato, tablas y contenedores. |
| TS-07 | TS-02, TS-04 | El módulo NFC consume los endpoints de vehículo. |
| TS-08 | TS-06, TS-07 | La geocerca se valida en el backend y se dispara desde la app. |
| TS-17 | TS-02, TS-06 | El extractor necesita el contrato de acreditación. |
| TS-18 | TS-17, TS-06 | El worker consume la salida del extractor. |
| TS-09 | TS-01 | Los datos sintéticos se calibran con el dataset real. |
| TS-10 | TS-06 | Reutiliza sesiones y estados de la API. |
| TS-11 | TS-07, TS-08, TS-10 | Flujo completo de fiscalización en la app. |
| TS-12 | TS-01, TS-09 | Entrena sobre el histórico y el sintético. |
| TS-13 | TS-10, TS-12 | El dashboard consume API y modelo. |
| TS-14 | TS-06, TS-18 | Prueba concurrencia y conciliación reales. |
| TS-15 | TS-08, TS-11 | Requiere flujo completo en dispositivos. |
| TS-19 | TS-06, TS-10, TS-04 | Extiende la API, la fiscalización y las pantallas. |
| TS-16 | Todas | Cierre documental y demo. |

## Orden de ejecución

**Sprint 1 — cerrar la base (03–09 dic)** · estado al 09/12

1. **TS-02** (documentación) — Completado. Contrato en v1.2.0 (27 rutas); TS-19 lo sube a v1.3.0 (32 rutas).
2. **TS-05** (Carlo) — Completado: `docker compose up` funciona y está en
   `master`. Decisión del equipo (09/12/2026): se trabaja **solo sobre
   `master`**, sin ramas `main`/`dev`; las tareas usan ramas `feat/TS-XX` y se
   integran por fast-forward.
3. **TS-03** (Carlo) — Completado (migraciones `0001`–`0009` y semilla
   provisional de los 11 tramos).
4. **TS-04** (Hector) — En Progreso: 13 pantallas conectadas al contrato con
   Riverpod; falta probarlas contra el backend real en un Android con NFC.

**Sprint 2 — núcleo (09 dic–04 ene)**

5. **TS-06** y **TS-10** (Carlo) — adelantadas y Completadas el 04/12.
6. **TS-04** (Hector) — cerrar con la app apuntando al backend de `docker compose`.
7. **TS-07** (Hector) — En Progreso: `servicios/lector_nfc.dart` lee UID y
   `codigo_impreso` del NDEF y la vinculación está cubierta por pruebas; falta
   la lectura real con un sticker físico (TS-15). **TS-17** (Anderson) arranca
   con el extractor sobre correos de ejemplo (`.eml`), sin buzón real.
8. **TS-08** (Hector) — En Progreso: `POST /parqueos` valida la geocerca con
   `ST_DWithin(...,15)` y la app bloquea el inicio fuera de zona o con
   `precision_m` > 15 m; falta la prueba en calle (TS-15).
9. **TS-18** (Carlo) cierra la conciliación: el worker IMAP llama a
   `POST /billetera/acreditaciones`, que ya existe. **Aplazada** por decisión
   del 09/12/2026: mientras tanto el saldo se carga con
   `python -m app.scripts.administracion recargar-saldo` y la única vía real
   sigue siendo el buzón de recaudación (no se pedirá API al banco).

10. **TS-19** (Hector) — Completado el 16/12: Reglamento SIMERT
    (Res. 33-A-2025) en BD, backend y app. Pendiente confirmar con la
    Ordenanza 050-2022 el monto de la boleta por no registro ($3,00
    provisional), la gracia y la tabla de sanciones.

**Sprints 3 y 4** según la tabla, respetando las dependencias.

## Notas de la sesión

- **[2026-11-30] GPE S6 — Tema claro/oscuro y diseño adaptable (bajo TS-04):**
  app Flutter en `mobile_app/` con `construirTema(Brightness)`, semilla
  institucional `#004B87`, `ThemeExtension<SimertEstadoColors>` con contraste
  WCAG AAA, selector `ValueNotifier<ThemeMode>` y tres pantallas responsivas:
  Principal (Anderson, 600 dp), Conductor (Hector, 480 dp) y Controlador
  (Carlo, 840 dp). `flutter analyze` limpio y 27 pruebas en verde.

- **[2026-12-03] TS-04 En Progreso — pantallas conectadas a la API:** capa
  `SimertApi` + Riverpod, 7 pantallas nuevas (login, vincular vehículo, iniciar
  y confirmar parqueo, fuera de zona, mis vehículos, novedad de VENCIDO) y 6
  conectadas (inicio conductor, mi parqueo, saldo, inicio controlador,
  resultado y búsqueda manual). `flutter analyze` limpio y 37 pruebas en verde
  contra una API falsa. Sigue En Progreso hasta probar con el backend de
  TS-06/TS-10 en un Android con NFC.

- **[2026-12-03] TS-02 Completado — paquete documental del Sprint 1:**
  se generaron `docs/openapi.yaml` (20 rutas, sobre de errores, idempotencia),
  `docs/MODELO_DATOS.md` (13 tablas, ampliado a 16 en v1.1.0; índices únicos parciales, PostGIS),
  `docs/CONVENCIONES.md`, `docs/ARQUITECTURA.md` (C4 + 10 ADR) y el SRS
  ampliado con criterios de aceptación y trazabilidad. Con esto TS-03, TS-04,
  TS-06 y TS-17 quedan desbloqueadas. **Reordenamiento:** TS-05 pasa a
  prioridad Alta y antes de TS-03; TS-17/TS-18 se mueven después de TS-06.
  Revisión pendiente del equipo el 04/12.

- **[2026-12-03] Contrato v1.1.0 (bajo TS-02):** se agregaron 6 rutas y 1
  operación nueva (registro, recuperación de contraseña, resumen y lista de
  verificaciones del controlador, novedades y foto de evidencia), el
  `codigo_impreso` del sticker y 3 tablas (`recuperaciones_contrasena`,
  `turnos_controlador`, `verificaciones`). TS-03 debe incluirlas en sus
  migraciones; TS-06 y TS-10 las implementan.

- **[2026-12-03] TS-05 En Progreso — entorno Docker:** `docker-compose.yml`
  levanta `db` (`postgis/postgis:16-3.4`, volumen y healthcheck), `backend`
  (FastAPI con `GET /v1/health` que consulta PostGIS, sobre de errores y logs
  JSON con `trace_id`) y `worker` (esqueleto de `worker_pagos` que cada
  `INTERVALO_SEGUNDOS` comprueba la API; IMAP y acreditación quedan para
  TS-17/TS-18). Variables en `.env` a partir de `.env.example`. Probado con
  `docker compose up --build`, `ruff check` y `pytest` (3 pruebas). Sin
  migraciones: son de TS-03. **Falta para cerrar:** crear las ramas `main` y
  `dev` en GitHub (hoy la rama por defecto es `master`); lo decide el equipo.

- **[2026-12-04] TS-03 Completado — esquema PostgreSQL + PostGIS:**
  `database/migrations/0001`–`0009` crean las 16 tablas de `MODELO_DATOS.md`
  (enums, índices GIST, `UNIQUE` parciales de NFC activo por vehículo, uid y
  código impreso, sesión activa por vehículo, orden pendiente por usuario,
  `UNIQUE(numero_comprobante)` y exclusión de turnos cruzados con
  `btree_gist`). `codigo_impreso` y `evidencia_ruta` se fusionaron en 0004 y
  0006, como permite §7. Todas son idempotentes: el servicio `migraciones` de
  `docker-compose.yml` las aplica en cada arranque y `database/migrar.sh` sirve
  fuera de Docker. **Semilla provisional:** el dataset KDD no está en el repo,
  así que los 11 tramos usan un eje recto de ~100 m por cuadra y 10 cajones
  (`database/seeds/tramos.geojson`); hay que reemplazarlos por el trazado y la
  capacidad reales y regenerar `0008_seeds.sql`.

- **[2026-12-04] TS-06 y TS-10 Completado — API REST v1.2.0:** `backend/`
  implementa las 27 rutas del contrato (auth con JWT y recuperación, vehículos
  y NFC, billetera, recargas y acreditación, parqueo por geocerca con reserva y
  reembolso, fiscalización con verificaciones, turno, infracciones y foto de
  evidencia). 61 pruebas `pytest` en verde contra PostGIS real, incluidas 10
  peticiones concurrentes de parqueo y 8 de acreditación (0 % doble débito y
  0 % doble abono). Consulta del controlador medida en local: p95 = 9 ms
  (< 500 ms). El contrato sube a v1.2.0 por la ruta de la foto
  (`GET /evidencias/{id}`). **Sigue pendiente:** TS-18 (worker IMAP que llama a
  `/billetera/acreditaciones`) y conectar la app (TS-07, TS-08, TS-11).

- **[2026-12-09] Corte del Sprint 1:** 5 tareas completadas (TS-01, TS-02,
  TS-03, TS-06, TS-10), 2 en progreso (TS-04, TS-05) y 11 por hacer. El backend
  (TS-03/TS-06/TS-10) está en la rama `feat/TS-06-api-backend` y la app
  conectada (TS-04) en `feat/TS-04-vistas-flutter`; ambas se integran en
  `master` junto con este tablero. La app se escribió contra el contrato v1.1.0 y el backend
  implementa v1.2.0, que solo agrega `GET /evidencias/{id}` y las respuestas
  409/404 de recargas e infracciones; al cerrar TS-04 hay que revisarlas.
  **Siguiente en la ruta crítica:** TS-17 → TS-18 (conciliación por correo).

- **Pendiente de evidencia:** TS-01 figura como completada según el reporte de
  Anderson, pero el notebook no está en el repositorio (`analytics_kdd/` no
  existe). Antes del cierre del Sprint 1 debe subirse o la tarea vuelve a
  "En Progreso". **Al 09/12 sigue sin subirse:** el equipo debe decidir si
  la tarea vuelve a "En Progreso".

- **[2026-12-14] GPE S7 integrada — recursos y localización (bajo TS-04):** se
  fusionaron `feat/gpe-s7-l10n` y `feat/gpe-s7-hector-recursos` sobre `master`
  (4 commits). Cambios: fuente Lato empaquetada y aplicada desde `construirTema`,
  logotipos en `assets/images/marca/` con `lib/recursos/imagenes.dart`,
  `locales_config.xml`, selector de idioma (teléfono / español / inglés),
  login migrado al ARB (17 → 0 textos) y pantalla de muestra tipográfica.
  `flutter analyze` limpio y **44 pruebas en verde**; `tool/contar_textos.py`
  queda en **216** textos. Avanza H4/H5 (tipografía) y H7 (recursos); siguen H2
  (ícono del lanzador), H3 (montos, fechas y «1 cajones»), H6 y H8.
  La rama `feat/gpe-s7-carlo-recursos` **no se fusiona**: duplica la misma
  entrega con otra infraestructura de l10n y otra fuente, y las vistas se van a
  rehacer, así que esa versión no será la final. TS-04 sigue **En Progreso**
  hasta probar la app contra el backend en un Android con NFC.

- **Pendiente de evidencia (actualizado al 14/12):** TS-01 ya tiene su notebook
  y su matriz en `analytics_kdd/`; queda sin efecto la observación anterior.

- **[2026-12-16] TS-19 Completado — Reglamento SIMERT (Res. 33-A-2025):**
  contrato v1.3.0 (32 rutas, 17 tablas con `evidencias_infraccion`),
  migraciones `0010` y `0011`, tarifas por fracciones (A 15 min, B 30 min,
  12,5 ¢ cada una), boleta `SIN_REGISTRO` sin sesión, tres fotos por boleta,
  plazo de 10 días hábiles, pago de la multa con saldo, consulta por placa y
  exoneraciones (discapacidad y eléctrico). En la app: boleta guiada con tres
  fotos, boleta por no registro desde el resultado o la búsqueda manual y la
  pestaña **Multas** del conductor. Backend: 87 pruebas en verde. App: 10
  pruebas nuevas en verde; siguen fallando las 8 que ya fallaban en `master`
  (desbordes con `textScaler` 2.0 y textos tras el rediseño). Detalle y
  pendientes en `docs/CONTEXTO_PROYECTO.md`.
