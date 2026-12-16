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
   - Cada sticker trae un **código impreso** (`LJ-XXXX-XXXX`, columna `nfc_tags.codigo_impreso`) grabado también en su NDEF: se guarda al vincular y sirve de respaldo manual para el controlador.
   - El **Controlador Municipal** (`RF-04`) sí escanea el sticker NFC del parabrisas para consultar en tiempo real el estado (`ACTIVO`, `EN_GRACIA`, `VENCIDO`, `SIN_SESION`), con respaldo de búsqueda manual por código impreso o placa. Cada consulta queda en `verificaciones` y se cuenta dentro de su turno (`turnos_controlador`).
   - **No existe "extender tiempo":** al iniciar se reserva el máximo continuo de la zona; al finalizar se cobra lo usado y se reembolsa el resto.
2. **Tarifas y Tiempos Oficiales (Ordenanza 050-2022):**
   - **Zona A (Centro Histórico, incluye calle 18 de Noviembre):** `$0.50 / hora`, fracciones de **15 min** (12,5 ¢), tiempo máximo continuo **2 horas (120 min)**.
   - **Zona B (Perímetro / sectores regulados):** `$0.25 / hora`, fracciones de **30 min** (12,5 ¢), tiempo máximo continuo **3 horas (180 min)**.
   - **Fracciones (Reglamento SIMERT, Res. 33-A-2025, Art. 12):** la tarjeta de $1,50 se divide en 12 fracciones; se cobran las fracciones iniciadas y el total se redondea una vez al centavo superior (ADR-0013).
   - **Tiempo de gracia:** **15 minutos** posteriores al vencimiento antes de marcar infracción.
   - **Sanciones de referencia:** 16–30 min ($3), 31–60 min ($5 + cepo), 61–120 min ($10 + cepo), >121 min ($40 + grúa).
3. **Reglamento SIMERT (Resolución 33-A-2025, TS-19):**
   - **Boleta de notificación** (Art. 14): por exceso de tiempo o por **no registrar la ocupación** (Art. 6), también a placas que no usan la app (la sanción va al propietario, Art. 19). Lleva número de boleta y **tres fotos** (incumplimiento, vehículo con placa y zona, boleta fijada). Monto por no registro **provisional** hasta tener el Art. 27 de la Ordenanza 050-2022.
   - **Plazo de 10 días hábiles** para impugnar ante la Comisaría o pagar voluntariamente (Art. 15-17); el pago puede hacerse con el saldo de la app.
   - **Consulta por placa** de las notificaciones desde la app (Art. 11).
   - **Exoneraciones** que solo asigna la administración: salvoconducto de discapacidad (gratis, máximo 2 h) y vehículos eléctricos (gratis) (Art. 8-9, Disp. Gral. Quinta).
4. **Recargas de Saldo sin Convenio Bancario (`RF-03`, `RNF-02`):**
   - Modelo tipo **PagoBox**: el conductor genera una orden de recarga (`ordenes_recarga`) con monto y código único (ej. `SIM-XXXX`) y transfiere a la cuenta del proyecto.
   - Un worker lee notificaciones oficiales en el correo de recaudación (filtrando remitentes bancarios verificados: Banco de Loja, Pichincha, Guayaquil), extrae monto, referencia y código mediante IA/parser estructurado, verifica unicidad en `comprobantes_bancarios` (`UNIQUE` en `numero_comprobante`) y acredita saldo en una transacción ACID (`0%` doble acreditación).
5. **Integridad Transaccional e Idempotencia (`RF-05`):**
   - Prohibidas las sesiones activas simultáneas para un mismo vehículo (`UNIQUE` parcial en BD).
   - Toda mutación crítica (`POST /parqueos`, `POST /billetera/acreditaciones`, `POST /infracciones/{id}/pago`) exige `Idempotency-Key` y bloqueo transaccional en PostgreSQL.
   - El reloj del servidor es la única fuente de verdad para calcular `vence_en`.

## 3. Arquitectura y Estructura del Monorepo
```text
simert-digital-nfc/
├── AGENTS.md                  # Memoria y reglas del proyecto para agentes IA
├── docs/
│   ├── CONTEXTO_PROYECTO.md   # Contexto técnico, datos KDD y decisiones
│   ├── SRS_GA-2.1.md          # Requisitos IEEE con criterios de aceptación (RF-01..06, RNF-01..05)
│   ├── TABLERO_SCRUM.md       # Backlog, dependencias y estado (TS-01..TS-18)
│   ├── openapi.yaml           # Contrato de API REST (fuente única de verdad JSON)
│   ├── MODELO_DATOS.md        # Diccionario de datos, constraints e índices PostGIS
│   ├── CONVENCIONES.md        # Nombres, dinero, fechas, errores, git y DoD
│   └── ARQUITECTURA.md        # C4, flujos críticos y ADR
├── backend/                   # API REST (FastAPI + SQLAlchemy/AsyncPG + Pydantic)
├── database/                  # Migraciones SQL PostgreSQL + PostGIS y semillas GeoJSON
├── worker_pagos/              # Ingesta IMAP/Gmail API + Extractor IA de comprobantes
├── mobile_app/                # App Flutter (Clean Architecture + Riverpod + nfc_manager)
├── analytics_kdd/             # Pipeline KDD (3,157 registros 18 de Noviembre) y modelos ML
└── docker-compose.yml         # PostgreSQL/PostGIS + Backend + Worker local
```

## 4. Modelo de Datos (17 tablas, `docs/MODELO_DATOS.md`)

| Grupo | Tablas |
| :--- | :--- |
| Identidad y vehículos | `usuarios`, `vehiculos`, `nfc_tags`, `recuperaciones_contrasena` |
| Billetera y recargas | `billeteras`, `movimientos_billetera`, `ordenes_recarga`, `comprobantes_bancarios` |
| Catálogo y parqueo | `zonas`, `tramos`, `sesiones_parqueo`, `infracciones`, `evidencias_infraccion` |
| Fiscalización | `turnos_controlador`, `verificaciones` |
| Soporte | `claves_idempotencia`, `auditoria` |

No se crean tablas, columnas ni tipos fuera de esta lista sin actualizar antes
`docs/MODELO_DATOS.md` y `docs/openapi.yaml` (contrato v1.3.0, 32 rutas).
Las pantallas de diseño (PDF "SIMERT Digital – Pantallas de la app") son solo
referencia visual: ante cualquier conflicto mandan este archivo y `docs/`.

## 5. Mapa de Documentos (qué leer antes de tocar código)

| Si vas a… | Lee primero |
| :--- | :--- |
| Crear o cambiar un endpoint o campo JSON | `docs/openapi.yaml` y `docs/CONVENCIONES.md` |
| Crear una tabla, índice o constraint | `docs/MODELO_DATOS.md` |
| Implementar una regla de negocio | `docs/SRS_GA-2.1.md` (criterios de aceptación) |
| Tomar una decisión de arquitectura | `docs/ARQUITECTURA.md` (ADR) y luego registrarla |
| Saber qué sigue | `docs/TABLERO_SCRUM.md` (dependencias y ruta crítica) |

## 6. Protocolo de Trabajo para Agentes (OpenCode / Claude / Codex / Gemini)
- **Contrato primero:** si un campo, endpoint o estado no existe en `docs/openapi.yaml`, **primero se agrega ahí** (y al `MODELO_DATOS.md` si toca persistencia) y recién después se implementa. Nunca inventes nombres de campos.
- **Trazabilidad Scrum:** al iniciar o terminar una tarea, actualiza su estado (`Por Hacer` -> `En Progreso` -> `Completado`) en `docs/TABLERO_SCRUM.md` e indica el ID (`TS-XX`) en los mensajes de commit (`feat(TS-03): ...`).
- **Memoria persistente:** toda decisión técnica relevante (esquema, contrato, umbral GPS, regla de cobro) se documenta en `docs/CONTEXTO_PROYECTO.md` y, si es estructural, como ADR en `docs/ARQUITECTURA.md`.
- **Alcance:** no modifiques módulos ajenos a la tarea. Si el cambio cruza `backend/`, `mobile_app/` y `database/`, se abre una tarea nueva en el tablero.

### Comandos por módulo

```bash
# Backend (cuando exista backend/)
cd backend && ruff check . && pytest

# Base de datos (cuando exista database/)
docker compose up -d db
psql "$DATABASE_URL" -f database/migrations/0001_extensiones.sql

# App móvil
cd mobile_app && flutter pub get && flutter analyze && flutter test

# Todo el entorno
docker compose up --build
```

### Definición de terminado (DoD)

1. Cumple el criterio de aceptación de su `TS-XX`.
2. `docs/openapi.yaml` y `docs/MODELO_DATOS.md` reflejan el cambio.
3. Pruebas automatizadas nuevas o actualizadas, en verde.
4. `flutter analyze` / `ruff check` sin observaciones.
5. `docs/TABLERO_SCRUM.md` actualizado a `Completado`.
