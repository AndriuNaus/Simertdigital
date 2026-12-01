# AGENTS.md — SIMERT Digital con NFC (Loja)

## 1. Rol y Contexto del Proyecto
Eres un agente de ingeniería de software que trabaja en **SIMERT Digital con NFC**, proyecto integrador de Quinto Semestre (Paralelo A) en la Universidad Internacional del Ecuador (UIDE, Loja).
- **Cliente:** Municipio de Loja (Dirección de Tránsito / SIMERT).
- **Equipo:**
  - **Anderson Bustos:** Minería de Datos (KDD), Arquitectura, Especificación SRS/OpenAPI y QA.
  - **Carlo Carrión:** Backend API REST (FastAPI/Node.js), PostgreSQL + PostGIS, Docker y Worker de conciliación bancaria.
  - **Hector Campoverde:** App Móvil Flutter (Android 10+), NFC nativo y validación espacial UI.
- **Objetivo del MVP (Semana 16):** Reemplazar las tarjetas físicas de papel del SIMERT de Loja por stickers NFC adheridos al parabrisas del vehículo, gestionando sesiones de parqueo mediante geocercas GPS, recargas validadas por correo bancario con IA (sin convenio bancario directo) y un dashboard analítico de ocupación.

## 2. Reglas de Negocio Inamovibles (Dominio SIMERT Loja — Ordenanza 050-2022)
1. **Flujo NFC (Vinculación Única + Fiscalización):**
   - El sticker NFC va **únicamente en el parabrisas del vehículo** (no hay tags en los cajones de la calle).
   - El conductor escanea el sticker **una sola vez** al registrar su vehículo (`RF-01`). La relación `(vehiculo_id, nfc_uid)` es única y no reasignable sin revocación administrativa.
   - Para iniciar o finalizar un parqueo (`RF-02`), el conductor **NO vuelve a escanear el NFC**: selecciona su vehículo en la app, se valida su ubicación GPS dentro de una geocerca autorizada en PostGIS (`ST_Contains` / `ST_DWithin` con margen urbano de 15 m) y se debita su saldo virtual.
   - El **Controlador Municipal** (`RF-04`) sí escanea el sticker NFC del parabrisas para consultar en tiempo real el estado (`ACTIVO`, `EN_GRACIA`, `VENCIDO`, `SIN_SESION`), con respaldo de búsqueda manual por placa.
2. **Tarifas y Tiempos Oficiales (Ordenanza 050-2022):**
   - **Zona A (Centro Histórico, incluye calle 18 de Noviembre):** `$0.50 / hora` (`$0.25 / 30 min`), tiempo máximo continuo **2 horas (120 min)**.
   - **Zona B (Perímetro / sectores regulados):** `$0.25 / hora`, tiempo máximo continuo **3 horas (180 min)**.
   - **Tiempo de gracia:** **15 minutos** posteriores al vencimiento antes de marcar infracción.
   - **Sanciones de referencia:** 16–30 min ($3), 31–60 min ($5 + cepo), 61–120 min ($10 + cepo), >121 min ($40 + grúa).
3. **Recargas de Saldo sin Convenio Bancario (`RF-03`, `RNF-02`):**
   - Modelo tipo **PagoBox**: el conductor genera una orden de recarga (`topup_orders`) con monto y código único (ej. `SIM-XXXX`) y transfiere a la cuenta del proyecto.
   - Un worker lee notificaciones oficiales en el correo de recaudación (filtrando remitentes bancarios verificados: Banco de Loja, Pichincha, Guayaquil), extrae monto, referencia y código mediante IA/parser estructurado, verifica unicidad en `bank_receipts` (`UNIQUE` en `numero_comprobante`) y acredita saldo en una transacción ACID (`0%` doble acreditación).
4. **Integridad Transaccional e Idempotencia (`RF-05`):**
   - Prohibidas las sesiones activas simultáneas para un mismo vehículo (`UNIQUE` parcial en BD).
   - Toda mutación crítica (`/parking/start`, `/wallet/credit`) exige `Idempotency-Key` y bloqueo transaccional en PostgreSQL.
   - El reloj del servidor es la única fuente de verdad para calcular `expires_at`.

## 3. Arquitectura y Estructura del Monorepo
```text
simert-digital-nfc/
├── AGENTS.md                  # Memoria y reglas del proyecto para agentes IA
├── docs/
│   ├── CONTEXTO_PROYECTO.md   # Contexto técnico, datos KDD y arquitectura
│   ├── SRS_GA-2.1.md          # Especificación de requisitos IEEE (RF-01..06, RNF-01..04)
│   ├── TABLERO_SCRUM.md       # Backlog y estado de tareas (TS-01..TS-18)
│   └── openapi.yaml           # Contrato de API REST (fuente única de verdad JSON)
├── backend/                   # API REST (FastAPI + SQLAlchemy/AsyncPG + Pydantic)
├── database/                  # Migraciones SQL PostgreSQL + PostGIS y semillas GeoJSON
├── worker_pagos/              # Ingesta IMAP/Gmail API + Extractor IA de comprobantes
├── mobile_app/                # App Flutter (Clean Architecture + Riverpod + nfc_manager)
├── analytics_kdd/             # Pipeline KDD (3,157 registros 18 de Noviembre) y modelos ML
└── docker-compose.yml         # PostgreSQL/PostGIS + Backend + Worker local
```

## 4. Protocolo de Trabajo para Agentes (OpenCode / Claude / Codex / Gemini)
- **Fuente única de verdad:** Antes de crear endpoints o modelos en Flutter/Python, consulta `docs/openapi.yaml` y `docs/SRS_GA-2.1.md`. No inventes nombres de campos JSON.
- **Trazabilidad Scrum:** Al iniciar o terminar una tarea, actualiza su estado (`Por Hacer` -> `En Progreso` -> `Completado`) en `docs/TABLERO_SCRUM.md` e indica el ID (`TS-XX`) en los mensajes de commit (`feat(TS-02): ...`).
- **Memoria persistente:** Si tomas una decisión técnica relevante (ej. esquema de tablas, contrato de endpoint, umbral GPS), documéntala en `docs/CONTEXTO_PROYECTO.md` antes de cerrar la sesión.
