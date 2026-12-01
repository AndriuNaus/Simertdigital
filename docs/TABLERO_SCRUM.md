# Tablero Scrum de Producción — SIMERT Digital con NFC (Loja)

> Sincronizado con la Especificación de Requisitos **GA-2.1** y la **Ordenanza Municipal 050-2022**.

## Resumen de Carga y Sprints
- **Total de tareas:** 18 (Completadas: 1 | En Progreso: 2 | Por Hacer: 15)
- **Responsables:** Anderson Bustos (6) · Carlo Carrión (6) · Hector Campoverde (5) · Equipo Completo (1)

## Backlog Técnico (TS-01 a TS-18)

| ID | Sprint | Módulo | Tarea Técnica | Criterio de Aceptación (DoD) | Responsable | IA | Inicio | Fin | Prioridad | Estado |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **TS-01** | Sprint 1: Arquitectura y Datos | Minería de Datos | Limpieza final y pipeline KDD (3,157 reg. 18 de Noviembre) | Notebook reproducible con 86 features codificadas y métricas EDA validadas. | Anderson Bustos | Gemini | 25/11/2026 | 28/11/2026 | Alta | **Completado** |
| **TS-02** | Sprint 1: Arquitectura y Datos | Ing. Software / Docs | Especificación SRS GA-2.1, contratos OpenAPI y reglas de negocio | Archivo `openapi.yaml` + diagrama C4 aprobados con tarifas Zona A ($0.50/h máx. 2h) / Zona B ($0.25/h máx. 3h), 15 min gracia, vinculación única vehículo-NFC y conciliación por correo. | Anderson Bustos | Gemini | 25/11/2026 | 30/11/2026 | Alta | **En Progreso** |
| **TS-03** | Sprint 1: Arquitectura y Datos | Bases de Datos (PostGIS) | Esquema PostgreSQL + PostGIS (11 tramos Zona A/B, unicidad NFC-Vehículo y recargas) | Migraciones SQL ejecutables con índices GIST, `UNIQUE(vehiculo_id, nfc_uid)`, `UNIQUE(numero_comprobante)` y tablas ACID con tarifas zonales. | Carlo Carrión | Codex | 27/11/2026 | 04/12/2026 | Alta | Por Hacer |
| **TS-04** | Sprint 1: Arquitectura y Datos | Móvil (Flutter) | Arquitectura Clean/Riverpod y prototipo UI Conductor/Agente (GPE S6: tema claro/oscuro y diseño adaptable) | Proyecto Flutter compilando en Android con navegación adaptable (600 dp), 3 pantallas responsivas (480 dp y 840 dp), temas claro/oscuro con `ThemeExtension`, contraste WCAG AA y `flutter analyze` limpio. | Hector Campoverde | Claude | 27/11/2026 | 06/12/2026 | Alta | **En Progreso** |
| **TS-05** | Sprint 1: Arquitectura y Datos | Equipo / Git & CI | Configuración monorepo GitHub, ramas y Docker Compose local | Contenedores levantando PostgreSQL+PostGIS y backend base con 1 comando. | Carlo Carrión | Codex | 05/12/2026 | 11/12/2026 | Media | Por Hacer |
| **TS-06** | Sprint 2: Core NFC y API | Redes / Backend API | API REST de autenticación JWT, billetera, débito atómico e inicio por GPS | Endpoints `/auth`, `/wallet/topup-request`, `/parking/start` (por geocerca GPS sin re-escanear NFC) y `/parking/stop` con idempotencia. | Carlo Carrión | Codex | 14/12/2026 | 22/12/2026 | Alta | Por Hacer |
| **TS-07** | Sprint 2: Core NFC y API | Móvil (Flutter) | Módulo nativo NFC para vinculación inicial única y lectura fiscalizadora | Registro único no reasignable del tag NFC vinculado a la placa en < 2s (sin volver a escanear al parquear) y lectura NDEF para controlador. | Hector Campoverde | Claude | 14/12/2026 | 23/12/2026 | Alta | Por Hacer |
| **TS-08** | Sprint 2: Core NFC y API | Móvil + PostGIS | Validación espacial GPS + Geocerca PostGIS (`ST_Contains`) | Bloqueo de inicio de sesión si el vehículo está fuera de tramo autorizado (margen 15m). | Hector Campoverde | Claude | 24/12/2026 | 02/01/2027 | Alta | Por Hacer |
| **TS-09** | Sprint 3: Simulación e Integración | Minería de Datos | Generador de datos sintéticos calibrado (flujo vehicular SIMERT) | Dataset sintético de 50,000 eventos horarios calibrado con distribuciones reales de Loja. | Anderson Bustos | Gemini | 05/01/2027 | 11/01/2027 | Media | Por Hacer |
| **TS-10** | Sprint 3: Simulación e Integración | Redes / Backend API | Endpoint de fiscalización en tiempo real para agente controlador | Respuesta < 500ms con estado (`Activo`, `En Gracia`, `Vencido`, `Sin Sesión`) y alerta de infracción. | Carlo Carrión | Codex | 05/01/2027 | 12/01/2027 | Alta | Por Hacer |
| **TS-11** | Sprint 3: Simulación e Integración | Móvil (Flutter) | Flujo completo Controlador: escaneo rápido, alerta sonora y respaldo manual | Verificación fluida de 10 vehículos consecutivos + búsqueda manual por placa/código. | Hector Campoverde | Claude | 12/01/2027 | 20/01/2027 | Alta | Por Hacer |
| **TS-12** | Sprint 3: Simulación e Integración | Minería de Datos | Modelos predictivos de ocupación (Random Forest / XGBoost) y métricas | Modelo entrenado con F1-Score >= 0.82 exportado para consumo del dashboard. | Anderson Bustos | Gemini | 13/01/2027 | 21/01/2027 | Media | Por Hacer |
| **TS-13** | Sprint 4: Analítica, QA y Defensa | Minería / Frontend | Dashboard analítico de ocupación por tramo y franja horaria | Visualización interactiva (Streamlit/Web) con mapas de calor de la calle 18 de Noviembre. | Anderson Bustos | Gemini | 22/01/2027 | 30/01/2027 | Media | Por Hacer |
| **TS-14** | Sprint 4: Analítica, QA y Defensa | QA / Backend | Pruebas automatizadas de concurrencia, doble acreditación bancaria y pérdida GPS | Suite `pytest`/`k6` pasando 50 peticiones concurrentes: 0% doble débito, 0% doble acreditación bancaria y rechazo de correos falsos. | Carlo Carrión | Codex | 22/01/2027 | 30/01/2027 | Alta | Por Hacer |
| **TS-15** | Sprint 4: Analítica, QA y Defensa | Equipo / Campo | Pruebas de campo reales en Loja (UIDE / Calle 18 de Noviembre) | Bitácora con >= 20 lecturas NFC en parabrisas reales y ajuste fino de umbral GPS. | Equipo Completo | Todos | 04/02/2027 | 09/02/2027 | Alta | Por Hacer |
| **TS-16** | Sprint 4: Analítica, QA y Defensa | Ing. Software / Docs | Informe técnico final, manual de despliegue y presentación tribunal | Documentación consolidada, APK firmada y demo ensayada para sustentación Semana 16. | Anderson Bustos | Gemini | 10/02/2027 | 15/02/2027 | Alta | Por Hacer |
| **TS-17** | Sprint 2: Core NFC y API | Minería / Backend IA | Pipeline IA para extracción y parseo de notificaciones bancarias por correo | Extractor con LLM/Pydantic procesando correos bancarios oficiales: extrae monto, fecha, referencia y código de orden con precisión >= 98%. | Anderson Bustos | Gemini | 24/12/2026 | 04/01/2027 | Alta | Por Hacer |
| **TS-18** | Sprint 2: Core NFC y API | Redes / Backend API | Servicio de conciliación y acreditación automática con filtro anti-fraude | Worker IMAP/Gmail API que valida remitente oficial, verifica unicidad de comprobante en BD y acredita saldo ACID (`0%` doble acreditación). | Carlo Carrión | Codex | 28/12/2026 | 04/01/2027 | Alta | Por Hacer |

## Notas de la sesión

- **[2026-11-30] GPE S6 — Tema claro/oscuro y diseño adaptable (bajo TS-04):**
  se creó la app Flutter en `mobile_app/` con `construirTema(Brightness)`, semilla
  institucional `#004B87`, `ThemeExtension<SimertEstadoColors>` con contraste WCAG AAA,
  selector `ValueNotifier<ThemeMode>` en la AppBar y tres pantallas responsivas:
  Principal (Anderson, 600 dp), Conductor (Hector, 480 dp) y Controlador
  (Carlo, 840 dp). `flutter analyze` sin observaciones y 27 pruebas en verde.
  Sin cambios en `backend/` ni `database/`.
