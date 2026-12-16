# Arquitectura — SIMERT Digital con NFC

> Vista C4, flujos críticos, despliegue y registro de decisiones (ADR).
> Toda decisión nueva se agrega aquí antes de implementarse.

## 1. Contexto (C4 — nivel 1)

```text
                    ┌──────────────────────────────┐
                    │   Conductor (app Flutter)    │
                    │  NFC + GPS + saldo virtual   │
                    └──────────────┬───────────────┘
                                   │ HTTPS/JSON
┌──────────────────┐   HTTPS   ┌───▼────────────────────────┐   IMAP/Gmail API
│ Controlador       │──────────▶│   SIMERT Digital API       │◀──────────────┐
│ (app Flutter)     │           │   FastAPI + PostgreSQL     │               │
└──────────────────┘           │   + PostGIS                │        ┌──────▼───────┐
                               └───┬────────────────────────┘        │ Correo de    │
                                   │ SQL                             │ recaudación  │
                            ┌──────▼───────┐                         │ (bancos)     │
                            │ PostgreSQL   │                         └──────▲───────┘
                            │ 16 + PostGIS │                                │
                            └──────────────┘                         ┌──────┴───────┐
                                                                     │ Worker de    │
                                                                     │ pagos (IA)   │
                                                                     └──────────────┘
```

Actores externos: conductores, controladores municipales y las notificaciones
de los bancos (Banco de Loja, Pichincha, Guayaquil). No existe integración
directa con los bancos: el correo es el canal de conciliación.

## 2. Contenedores (C4 — nivel 2)

| Contenedor | Tecnología | Responsabilidad |
| :--- | :--- | :--- |
| `mobile_app` | Flutter 3.47 / Dart 3.13, Riverpod, `nfc_manager`, `geolocator`, `dio` | UI del conductor y del controlador; lectura NFC; GPS; tema claro/oscuro. |
| `backend` | Python 3.11, FastAPI, Pydantic v2, SQLAlchemy async, GeoAlchemy2 | Reglas de negocio, geocercas, billetera, fiscalización, JWT. |
| `database` | PostgreSQL 16 + PostGIS 3.4 | Persistencia, integridad (índices únicos, checks), geocercas. |
| `worker_pagos` | Python 3.11, IMAP/Gmail API, parser estructurado (LLM + validación Pydantic) | Leer correos bancarios y llamar a `/billetera/acreditaciones`. |
| `analytics_kdd` | Jupyter, pandas, scikit-learn/XGBoost | Limpieza de los 3,157 registros y modelos de ocupación. |
| `docker-compose` | Docker Compose | Levantar `db`, `backend` y `worker` con un comando. |

## 3. Componentes del backend (C4 — nivel 3)

```text
backend/app/
├── api/                # Routers por recurso (auth, vehiculos, billetera, parqueos, fiscalizacion, zonas)
├── core/               # Configuración, seguridad JWT, logging, manejo de errores
├── domain/             # Entidades y reglas puras (tarifas, bloques, estados fiscales)
├── repositories/       # Acceso a datos (SQLAlchemy async); única capa con SQL
├── services/           # Casos de uso: iniciar_parqueo, finalizar_parqueo, acreditar_recarga
├── schemas/            # Modelos Pydantic espejo de docs/openapi.yaml
└── main.py
```

Regla de dependencias: `api → services → repositories → domain`. Un router no
importa SQLAlchemy; un repositorio no conoce HTTP.

## 4. Flujos críticos

### 4.1 Inicio de sesión de parqueo (RF-02)

```text
App                 API                         BD
 │  POST /parqueos   │                           │
 │  Idempotency-Key  │                           │
 ├──────────────────▶│ 1. valida token/rol       │
 │                   │ 2. busca idempotencia ───▶│
 │                   │ 3. BEGIN SERIALIZABLE     │
 │                   │ 4. ST_DWithin(15 m) ─────▶│
 │                   │ 5. lock billetera ───────▶│
 │                   │ 6. valida saldo >= máximo │
 │                   │ 7. debita reserva ───────▶│
 │                   │ 8. INSERT sesión ACTIVA ─▶│  (índice único parcial)
 │                   │ 9. guarda idempotencia ──▶│
 │                   │10. COMMIT                 │
 │◀──────────────────┤ 201 SesionParqueo         │
```

Si dos peticiones llegan a la vez, la segunda choca con
`ux_sesion_activa_por_vehiculo` y responde `409 SESION_ACTIVA_EXISTENTE`.

### 4.2 Acreditación de recarga (RF-03)

```text
Worker                API                      BD
 │ GET correo (IMAP)   │                        │
 │ parsea + valida     │                        │
 │ POST /acreditaciones│                        │
 ├────────────────────▶│ BEGIN SERIALIZABLE     │
 │                     │ UNIQUE(numero_comprob.)│
 │                     │ orden PENDIENTE ──────▶│
 │                     │ INSERT movimiento ────▶│
 │                     │ UPDATE saldo ─────────▶│
 │                     │ UPDATE orden PAGADA ──▶│
 │◀────────────────────┤ 200 {aplicada: true}   │
```

Un comprobante repetido no vuelve a acreditar: la restricción `UNIQUE` y el
estado `APLICADO` lo impiden incluso con reintentos concurrentes.

## 5. Despliegue

```yaml
services:
  db:        # postgres:16 + postgis, volumen persistente, healthcheck
  backend:   # uvicorn app.main:app --host 0.0.0.0 --port 8000
  worker:    # python -m worker_pagos.main (cron cada 5 min)
```

- `backend` y `worker` esperan el `healthcheck` de `db`.
- Migraciones al arrancar: `alembic upgrade head` (o `psql -f` en el MVP).
- Variables sensibles por `.env` (nunca en el repositorio).
- Logs JSON con `trace_id` para correlacionar app, API y worker.

## 6. Decisiones de arquitectura (ADR)

### ADR-0001 — Monorepo con módulos independientes

**Contexto:** tres integrantes, un solo entregable y despliegue conjunto.
**Decisión:** un repositorio con `backend/`, `database/`, `mobile_app/`,
`worker_pagos/` y `analytics_kdd/`, cada uno con su propio gestor de
dependencias y pruebas.
**Consecuencias:** un solo PR por tarea; el CI ejecuta solo lo que cambió; se
evita duplicar el contrato.

### ADR-0002 — FastAPI + SQLAlchemy async + Pydantic v2

**Contexto:** API pequeña, equipo con Python y necesidad de documentación viva.
**Decisión:** FastAPI con SQLAlchemy 2.0 async y Pydantic v2.
**Consecuencias:** OpenAPI generado automáticamente (se contrasta con
`docs/openapi.yaml`), tipado fuerte y buen rendimiento con `asyncpg`.

### ADR-0003 — Geocerca con PostGIS y margen de 15 m

**Contexto:** el GPS urbano tiene error de ±10 m y las cuadras son estrechas.
**Decisión:** guardar el eje del tramo (`LineString`) y generar la geocerca con
`ST_Buffer(geom::geography, 15)`; validar con `ST_DWithin(geom::geography,
punto, 15)`.
**Consecuencias:** una sola fuente de verdad espacial; el margen absorbe el
error del GPS sin invadir cuadras vecinas. Se descarta validar en el cliente.

### ADR-0004 — Dinero en centavos enteros

**Contexto:** tarifas de 25, 50 y 125 centavos; errores de redondeo con
`float` producen descuadres contables.
**Decisión:** `BIGINT`/`int` en centavos en base, API y app.
**Consecuencias:** sumas exactas; el formato `$0.25` se aplica solo al mostrar.

### ADR-0005 — Idempotencia en tabla + índice único parcial

**Contexto:** redes móviles inestables y riesgo de doble débito o doble
acreditación.
**Decisión:** tabla `claves_idempotencia` (endpoint + clave, huella SHA-256,
respuesta guardada) y `UNIQUE (vehiculo_id) WHERE estado = 'ACTIVA'` para la
sesión.
**Consecuencias:** reintentos seguros sin lógica especial en el cliente; la
base es la última línea de defensa ante condiciones de carrera.

### ADR-0006 — Conciliación por correo, sin convenio bancario

**Contexto:** el municipio no tiene integración directa con los bancos; se
imita el modelo PagoBox.
**Decisión:** orden de recarga con código `SIM-XXXX`; el worker lee el correo
de recaudación, valida el remitente contra una lista blanca y extrae los datos
con salida estructurada validada por Pydantic.
**Consecuencias:** no se depende de APIs bancarias; el riesgo se mitiga con
lista blanca de remitentes, `UNIQUE(numero_comprobante)` y auditoría.
**Alternativa descartada:** pedir una API de verificación a Banco de Loja; exige
un convenio comercial y del Municipio (la cuenta no es del equipo), inviable en
el semestre. Ver `CONTEXTO_PROYECTO.md`, 09/12/2026.

### ADR-0007 — NFC único y no reasignable

**Contexto:** el sticker va en el parabrisas y no debe clonarse ni transferirse.
**Decisión:** `UNIQUE(uid) WHERE estado='ACTIVO'` y
`UNIQUE(vehiculo_id) WHERE estado='ACTIVO'`; la reasignación exige revocación
administrativa auditada.
**Consecuencias:** un sticker robado no sirve en otro vehículo; el conductor
debe pedir reposición.

### ADR-0008 — Cobro prepago por bloques de 25 centavos con reembolso

**Contexto:** la ordenanza fija $0.50/h (A) y $0.25/h (B); el cobro por minuto
produce fracciones de centavo.
**Decisión:** bloque mínimo de 25 ¢ con duración según zona (A: 30 min,
B: 60 min). Al iniciar se reserva el costo máximo (A: 100 ¢, B: 75 ¢) y al
finalizar se cobran los bloques usados y se reembolsa el resto.
**Consecuencias:** aritmética exacta, sin saldo negativo y sin deudas; una
sesión muy corta cuesta un bloque completo (documentado en el SRS).
**Estado:** reemplazada en la duración del bloque por ADR-0013 (se mantienen la
reserva del máximo y el reembolso).

### ADR-0009 — Flutter con Material 3 y tema por extensión

**Contexto:** práctica GPE S6 y requisito de accesibilidad.
**Decisión:** semilla `#004B87`, una función `construirTema(Brightness)`,
`ThemeExtension<SimertEstadoColors>` y `ValueNotifier<ThemeMode>`.
**Consecuencias:** cero colores literales en pantallas, contraste AAA y modo
claro/oscuro conmutables en caliente.

### ADR-0010 — JWT con roles y token de servicio

**Contexto:** tres tipos de usuario con permisos distintos y un worker sin
usuario humano.
**Decisión:** JWT `Bearer` con claim `rol`; el worker usa un token de rol
`SERVICIO` limitado a `/billetera/acreditaciones`.
**Consecuencias:** autorización simple y sin sesiones en servidor; la rotación
del token de servicio se hace por variable de entorno.

### ADR-0011 — Recuperación de contraseña con token de un solo uso

**Contexto:** el conductor necesita restablecer su contraseña sin intervención
de la Dirección de Tránsito.
**Decisión:** tabla `recuperaciones_contrasena` que guarda solo el SHA-256 del
token, vigencia de 30 min y `usado_en`. `POST /auth/recuperacion` responde
siempre `202` para no revelar qué cuentas existen.
**Consecuencias:** un token filtrado de la base no sirve; el envío de correo
reutiliza la cuenta de servicio del worker.

### ADR-0012 — Registro de verificaciones y turnos del controlador

**Contexto:** la pantalla del controlador muestra su turno, sector y contadores
de vehículos verificados, y la lista de últimas verificaciones.
**Decisión:** tabla append-only `verificaciones` (una fila por consulta) y tabla
`turnos_controlador` con exclusión de cruces (`btree_gist`). Los contadores se
calculan con `GROUP BY estado_fiscal` desde el inicio del turno.
**Consecuencias:** los datos sirven también al dashboard (TS-13); los turnos se
cargan por semilla en el MVP, sin endpoint de administración.

### ADR-0013 — Fracciones de la tarjeta SIMERT (Reglamento, Art. 12)

**Contexto:** la Resolución 33-A-2025 fija la tarjeta física y digital en
$1,50 dividida en 12 fracciones (12,5 ¢): 15 min en Zona A y 30 min en Zona B.
Con bloques de 25 ¢ (ADR-0008) una estancia corta costaba el doble que con la
tarjeta, contra el principio pro-consumidor (Art. 4 num. 7). El dinero sigue en
centavos enteros (ADR-0004).
**Decisión:** `bloque_minutos` pasa a ser la duración de una fracción (A 15,
B 30). El total de N fracciones es `ceil(N × tarifa_hora × bloque / 60)`,
redondeado una sola vez al final: 13, 25, 38, 50 … 100 ¢. La sesión guarda
`tarifa_hora_centavos` como snapshot; las sesiones anteriores conservan su
cobro (25 ¢ cada 30 min da lo mismo con la fórmula).
**Consecuencias:** el máximo por sesión no cambia (A 100 ¢, B 75 ¢); las
fracciones impares redondean medio centavo hacia arriba.

### ADR-0014 — Boleta de notificación del Reglamento SIMERT

**Contexto:** el reglamento exige notificar el exceso de tiempo y también el no
registro (Art. 6), con tres fotos (Art. 14), un término de 10 días para impugnar
o pagar (Art. 15-17) y consulta por placa en la app (Art. 11).
**Decisión:** `infracciones` admite `motivo = SIN_REGISTRO` sin sesión y con
placa aunque no esté en la app; agrega `numero_boleta`, `vence_plazo_en`
(10 días hábiles de lunes a viernes, hora de Loja) y la tabla
`evidencias_infraccion` (una foto por tipo). El pago voluntario usa la
billetera (concepto `MULTA`, idempotente). La administración registra
impugnación, remisión y anulación; la Comisaría y el título de crédito quedan
fuera de la app. Exoneraciones (discapacidad y eléctricos) solo por `ADMIN`.
**Consecuencias:** `evidencia_ruta`/`evidencia_url` quedan por compatibilidad;
el monto `SIN_REGISTRO` es configurable y provisional hasta tener el Art. 27 de
la Ordenanza 050-2022; los feriados no se descuentan del plazo.

## 7. Riesgos y mitigaciones

| Riesgo | Impacto | Mitigación |
| :--- | :--- | :--- |
| Error de GPS mayor a 15 m | Rechazo de un parqueo legítimo | Margen de 15 m + mensaje con distancia al tramo + `GPS_IMPRECISO` cuando la app reporta baja precisión |
| Sticker ilegible en la calle | El controlador no puede verificar | Búsqueda manual por `codigo_impreso` o placa |
| Correo bancario con formato nuevo | Recarga no acreditada | Parser con validación estricta y bandeja de revisión manual |
| Suplantación de remitente | Acreditación fraudulenta | Lista blanca de dominios + verificación de `numero_comprobante` |
| Concurrencia en el saldo | Doble débito | Transacción `SERIALIZABLE`, `FOR UPDATE`, checks e idempotencia |
| NFC clonado | Uso indebido | UID único activo + revocación auditada |

## 8. Trazabilidad documental

| Documento | Rol |
| :--- | :--- |
| `docs/SRS_GA-2.1.md` | Qué debe hacer el sistema y cómo se acepta |
| `docs/openapi.yaml` | Contrato HTTP (fuente única de verdad) |
| `docs/MODELO_DATOS.md` | Esquema y restricciones de integridad |
| `docs/CONVENCIONES.md` | Cómo se nombra, formatea y prueba |
| `docs/TABLERO_SCRUM.md` | Orden de ejecución y estado |
| `AGENTS.md` | Reglas para agentes de IA |
