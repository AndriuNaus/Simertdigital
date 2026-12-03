# Modelo de Datos — SIMERT Digital con NFC

> Fuente de verdad del esquema PostgreSQL 16 + PostGIS 3.4.
> Las migraciones reales viven en `database/migrations/` (tarea **TS-03**).
> El contrato JSON que consume este modelo es `docs/openapi.yaml`.

## 1. Convenciones del esquema

| Tema | Decisión |
| :--- | :--- |
| Nombres | Tablas y columnas en `snake_case` español. Excepción histórica: `ordenes_recarga` y `comprobantes_bancarios` sustituyen a los nombres `topup_orders` / `bank_receipts` citados en versiones previas de `AGENTS.md`. |
| Claves primarias | `UUID` generado con `gen_random_uuid()` (pgcrypto). |
| Fechas | `TIMESTAMPTZ` en UTC. La zona `America/Guayaquil` se aplica solo en presentación. |
| Dinero | `BIGINT` en **centavos**. Prohibido `FLOAT`/`REAL`. |
| Enumeraciones | Tipos `ENUM` de PostgreSQL, espejo de los `enum` del OpenAPI. |
| Borrado | Lógico (`activo`, `estado`) en entidades con historial; nunca `DELETE` físico de sesiones, movimientos ni comprobantes. |
| Auditoría | Toda mutación sensible escribe en `auditoria` dentro de la misma transacción. |

## 2. Diagrama entidad-relación

```text
usuarios 1───N vehiculos 1───1 nfc_tags (activo)
    │                │
    │                └──N sesiones_parqueo 1───N infracciones
    │                          │
    │                          └──N movimientos_billetera
    │
    ├──1 billeteras 1──N movimientos_billetera
    ├──N ordenes_recarga 1──1 comprobantes_bancarios
    └──N auditoria

zonas 1──N tramos 1──N sesiones_parqueo
claves_idempotencia (independiente, por endpoint)
```

## 3. Diccionario de tablas

### 3.1 `usuarios`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK, `gen_random_uuid()` |
| `identificacion` | `VARCHAR(13)` | `UNIQUE NOT NULL`, solo dígitos |
| `nombres`, `apellidos` | `VARCHAR(80)` | `NOT NULL` |
| `email` | `CITEXT` | `UNIQUE`, nullable |
| `contrasena_hash` | `TEXT` | `NOT NULL` (Argon2id) |
| `rol` | `rol_usuario` | `NOT NULL` — `CONDUCTOR`, `CONTROLADOR`, `ADMIN`, `SERVICIO` |
| `activo` | `BOOLEAN` | `NOT NULL DEFAULT true` |
| `creado_en`, `actualizado_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |

### 3.2 `vehiculos`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `usuario_id` | `UUID` | FK → `usuarios(id)`, `ON DELETE RESTRICT` |
| `placa` | `VARCHAR(8)` | `UNIQUE NOT NULL`, `CHECK (placa = upper(placa))` |
| `marca`, `modelo` | `VARCHAR(60)` | `NOT NULL` |
| `anio` | `SMALLINT` | `CHECK (anio BETWEEN 1950 AND 2100)` |
| `color` | `VARCHAR(30)` | nullable |
| `creado_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |

Índices: `idx_vehiculos_usuario (usuario_id)`.

### 3.3 `nfc_tags`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `vehiculo_id` | `UUID` | FK → `vehiculos(id)` |
| `uid` | `VARCHAR(32)` | `NOT NULL` |
| `estado` | `nfc_estado` | `NOT NULL DEFAULT 'ACTIVO'` |
| `vinculado_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |
| `revocado_en` | `TIMESTAMPTZ` | nullable |
| `revocado_por` | `UUID` | FK → `usuarios(id)`, nullable |
| `motivo_revocacion` | `TEXT` | nullable |

```sql
-- Un solo sticker activo por vehículo y un UID no reutilizable (RF-01 / RF-05).
CREATE UNIQUE INDEX ux_nfc_vehiculo_activo
  ON nfc_tags (vehiculo_id) WHERE estado = 'ACTIVO';
CREATE UNIQUE INDEX ux_nfc_uid_activo
  ON nfc_tags (uid) WHERE estado = 'ACTIVO';

ALTER TABLE nfc_tags ADD CONSTRAINT ck_nfc_revocacion
  CHECK ((estado = 'REVOCADO') = (revocado_en IS NOT NULL));
```

### 3.4 `billeteras`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `usuario_id` | `UUID` | `UNIQUE NOT NULL`, FK → `usuarios(id)` |
| `saldo_centavos` | `BIGINT` | `NOT NULL DEFAULT 0`, `CHECK (saldo_centavos >= 0)` |
| `actualizado_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |

> El saldo nunca se actualiza sin insertar el movimiento correspondiente: ambos
> ocurren en la misma transacción (`SERIALIZABLE`).

### 3.5 `movimientos_billetera` (libro mayor append-only)

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `billetera_id` | `UUID` | FK → `billeteras(id)` |
| `tipo` | `movimiento_tipo` | `CREDITO` \| `DEBITO` |
| `concepto` | `movimiento_concepto` | `RECARGA` \| `PARQUEO` \| `REEMBOLSO` \| `AJUSTE` \| `REVERSO` |
| `monto_centavos` | `BIGINT` | `CHECK (monto_centavos > 0)` |
| `saldo_resultante_centavos` | `BIGINT` | `CHECK (>= 0)` |
| `referencia` | `VARCHAR(64)` | código `SIM-XXXX` o id de sesión |
| `sesion_id` | `UUID` | FK → `sesiones_parqueo(id)`, nullable |
| `orden_id` | `UUID` | FK → `ordenes_recarga(id)`, nullable |
| `creado_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |

Índice: `idx_mov_billetera (billetera_id, creado_en DESC)`.
Sin `UPDATE` ni `DELETE`: los errores se corrigen con un movimiento `REVERSO`.

### 3.6 `ordenes_recarga`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `usuario_id` | `UUID` | FK → `usuarios(id)` |
| `codigo` | `VARCHAR(8)` | `UNIQUE NOT NULL`, formato `SIM-[A-Z0-9]{4}` |
| `monto_centavos` | `BIGINT` | `CHECK (monto_centavos BETWEEN 100 AND 50000)` |
| `estado` | `orden_estado` | `PENDIENTE` \| `PAGADA` \| `EXPIRADA` \| `ANULADA` |
| `expira_en` | `TIMESTAMPTZ` | `NOT NULL` (`creada_en + 24 h`) |
| `creada_en`, `pagada_en` | `TIMESTAMPTZ` | `pagada_en` nullable |

Índice: `idx_ordenes_usuario_estado (usuario_id, estado)`.
Regla: solo puede existir **una orden `PENDIENTE` por usuario** (índice único parcial).

```sql
CREATE UNIQUE INDEX ux_orden_pendiente_por_usuario
  ON ordenes_recarga (usuario_id) WHERE estado = 'PENDIENTE';
```

### 3.7 `comprobantes_bancarios`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `numero_comprobante` | `VARCHAR(64)` | **`UNIQUE NOT NULL`** (RNF-02) |
| `mensaje_id` | `VARCHAR(255)` | `UNIQUE NOT NULL` (evita reprocesar el mismo correo) |
| `banco` | `banco_enum` | `BANCO_DE_LOJA` \| `PICHINCHA` \| `GUAYAQUIL` |
| `remitente` | `TEXT` | `NOT NULL` |
| `asunto` | `TEXT` | nullable |
| `monto_centavos` | `BIGINT` | `CHECK (> 0)` |
| `referencia` | `VARCHAR(64)` | código `SIM-XXXX` detectado |
| `orden_id` | `UUID` | FK → `ordenes_recarga(id)`, nullable |
| `recibido_en` | `TIMESTAMPTZ` | `NOT NULL` (fecha del correo) |
| `procesado_en` | `TIMESTAMPTZ` | nullable |
| `estado` | `comprobante_estado` | `PENDIENTE` \| `APLICADO` \| `RECHAZADO` \| `DUPLICADO` |
| `motivo_rechazo` | `TEXT` | nullable |

### 3.8 `zonas`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `codigo` | `CHAR(1)` | `UNIQUE`, `CHECK (codigo IN ('A','B'))` |
| `nombre` | `VARCHAR(60)` | `NOT NULL` |
| `tarifa_hora_centavos` | `SMALLINT` | `CHECK (> 0)` |
| `tarifa_bloque_centavos` | `SMALLINT` | `CHECK (> 0)` |
| `bloque_minutos` | `SMALLINT` | `CHECK (> 0)` |
| `maximo_minutos` | `SMALLINT` | `CHECK (maximo_minutos % bloque_minutos = 0)` |
| `gracia_minutos` | `SMALLINT` | `NOT NULL DEFAULT 15` |

> **Decisión de cobro:** el bloque mínimo siempre cuesta 25 centavos, pero su
> duración depende de la zona (A: 30 min, B: 60 min). Así se respeta
> `$0.50/h` y `$0.25/h` sin fracciones de centavo.
> Costo máximo por sesión: Zona A = 4 × 25 = 100 centavos; Zona B = 3 × 25 = 75.

### 3.9 `tramos`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `zona_id` | `UUID` | FK → `zonas(id)` |
| `nombre` | `VARCHAR(120)` | `NOT NULL` |
| `desde_calle`, `hasta_calle` | `VARCHAR(120)` | nullable |
| `capacidad_cajones` | `SMALLINT` | `CHECK (> 0)` |
| `longitud_m` | `NUMERIC(8,2)` | nullable |
| `geom` | `GEOMETRY(LineString, 4326)` | `NOT NULL`, eje del tramo |
| `geocerca` | `GEOMETRY(Polygon, 4326)` | `NOT NULL`, buffer de 15 m |

```sql
CREATE INDEX idx_tramos_geom     ON tramos USING GIST (geom);
CREATE INDEX idx_tramos_geocerca ON tramos USING GIST (geocerca);

-- La geocerca se genera desde el eje para que nunca quede desalineada.
CREATE OR REPLACE FUNCTION trg_tramos_geocerca() RETURNS trigger AS $$
BEGIN
  NEW.geocerca := ST_Buffer(NEW.geom::geography, 15)::geometry;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
```

### 3.10 `sesiones_parqueo`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `vehiculo_id` | `UUID` | FK → `vehiculos(id)` |
| `tramo_id` | `UUID` | FK → `tramos(id)` |
| `estado` | `sesion_estado` | `ACTIVA` \| `FINALIZADA` \| `EXPIRADA` |
| `inicio_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` (reloj del servidor) |
| `vence_en` | `TIMESTAMPTZ` | `NOT NULL`, `CHECK (vence_en > inicio_en)` |
| `fin_en` | `TIMESTAMPTZ` | nullable, `CHECK (fin_en IS NULL OR fin_en >= inicio_en)` |
| `tarifa_bloque_centavos` | `SMALLINT` | snapshot de la zona al iniciar |
| `bloque_minutos` | `SMALLINT` | snapshot |
| `maximo_minutos` | `SMALLINT` | snapshot |
| `monto_reservado_centavos` | `INTEGER` | `CHECK (> 0)` |
| `monto_cobrado_centavos` | `INTEGER` | nullable, `CHECK (>= 0)` |
| `reembolso_centavos` | `INTEGER` | nullable, `CHECK (>= 0)` |
| `latitud`, `longitud` | `NUMERIC(9,6)` | punto declarado por la app |
| `idempotency_key` | `UUID` | `UNIQUE NOT NULL` |
| `creada_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |

```sql
-- RF-05: una sola sesión ACTIVA por vehículo, garantizado por la base.
CREATE UNIQUE INDEX ux_sesion_activa_por_vehiculo
  ON sesiones_parqueo (vehiculo_id) WHERE estado = 'ACTIVA';

CREATE INDEX idx_sesiones_vehiculo ON sesiones_parqueo (vehiculo_id, inicio_en DESC);
```

> El `vence_en` se calcula **solo** con `now()` del servidor:
> `vence_en = inicio_en + (maximo_minutos || ' minutes')::interval`.

### 3.11 `infracciones`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `UUID` | PK |
| `sesion_id` | `UUID` | FK → `sesiones_parqueo(id)` |
| `vehiculo_id` | `UUID` | FK → `vehiculos(id)` |
| `controlador_id` | `UUID` | FK → `usuarios(id)` |
| `minutos_excedidos` | `INTEGER` | `CHECK (minutos_excedidos >= 16)` |
| `monto_centavos` | `INTEGER` | calculado por el servidor |
| `cepo`, `grua` | `BOOLEAN` | `NOT NULL DEFAULT false` |
| `estado` | `infraccion_estado` | `REGISTRADA` \| `PAGADA` \| `ANULADA` |
| `observacion` | `TEXT` | nullable |
| `creada_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |

Índice: `idx_infracciones_sesion (sesion_id)`.

### 3.12 `claves_idempotencia`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `endpoint` | `VARCHAR(120)` | PK compuesta |
| `clave` | `UUID` | PK compuesta |
| `huella_solicitud` | `CHAR(64)` | SHA-256 del cuerpo normalizado |
| `codigo_estado` | `SMALLINT` | respuesta original |
| `respuesta` | `JSONB` | respuesta original |
| `creada_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |
| `expira_en` | `TIMESTAMPTZ` | `NOT NULL` (`creada_en + 24 h`) |

```sql
PRIMARY KEY (endpoint, clave);
CREATE INDEX idx_idempotencia_expira ON claves_idempotencia (expira_en);
```

Comportamiento: misma clave + misma huella → se devuelve `respuesta` con
`codigo_estado`. Misma clave + huella distinta → `409 IDEMPOTENCIA_CONFLICTO`.

### 3.13 `auditoria`

| Columna | Tipo | Restricciones |
| :--- | :--- | :--- |
| `id` | `BIGSERIAL` | PK |
| `actor_id` | `UUID` | FK → `usuarios(id)`, nullable (procesos) |
| `accion` | `VARCHAR(60)` | `NFC_REVOCADO`, `RECARGA_ACREDITADA`, `SESION_INICIADA`, … |
| `entidad` | `VARCHAR(60)` | tabla afectada |
| `entidad_id` | `TEXT` | PK lógica del registro |
| `datos` | `JSONB` | antes/después |
| `creado_en` | `TIMESTAMPTZ` | `NOT NULL DEFAULT now()` |

Índice: `idx_auditoria_entidad (entidad, entidad_id)`.

## 4. Estados derivados (no se almacenan)

```sql
CREATE OR REPLACE FUNCTION estado_fiscal(p_sesion sesiones_parqueo,
                                         p_ahora TIMESTAMPTZ DEFAULT now())
RETURNS TEXT LANGUAGE sql STABLE AS $$
  SELECT CASE
    WHEN p_sesion.estado = 'FINALIZADA' THEN 'SIN_SESION'
    WHEN p_ahora <  p_sesion.vence_en THEN 'ACTIVO'
    WHEN p_ahora <  p_sesion.vence_en + interval '15 minutes' THEN 'EN_GRACIA'
    ELSE 'VENCIDO'
  END;
$$;

CREATE OR REPLACE FUNCTION sugerir_infraccion(p_minutos_excedidos INTEGER)
RETURNS TABLE (monto_centavos INTEGER, cepo BOOLEAN, grua BOOLEAN)
LANGUAGE sql IMMUTABLE AS $$
  SELECT monto, cepo, grua FROM (VALUES
    ( 16,  30,  300, false, false),  -- 16 a 30 min
    ( 31,  60,  500, true,  false),  -- 31 a 60 min
    ( 61, 120, 1000, true,  false),  -- 61 a 120 min
    (121, 100000, 4000, true, true)  -- más de 120 min
  ) AS t(desde, hasta, monto, cepo, grua)
  WHERE p_minutos_excedidos BETWEEN desde AND hasta;
$$;
```

## 5. Consultas de referencia

**Geocerca con margen de 15 m (RF-02):**

```sql
SELECT t.id, t.nombre, z.codigo AS zona
FROM tramos t
JOIN zonas z ON z.id = t.zona_id
WHERE ST_DWithin(t.geom::geography,
                 ST_SetSRID(ST_MakePoint($longitud, $latitud), 4326)::geography,
                 15)
ORDER BY ST_Distance(t.geom::geography,
                     ST_SetSRID(ST_MakePoint($longitud, $latitud), 4326)::geography)
LIMIT 1;
```

**Sesión activa del vehículo:**

```sql
SELECT * FROM sesiones_parqueo
WHERE vehiculo_id = $1 AND estado = 'ACTIVA'
FOR UPDATE;  -- dentro de la transacción de inicio
```

**Liquidación al finalizar:**

```sql
-- minutos = ceil(extract(epoch from (fin_en - inicio_en)) / 60)
-- bloques = GREATEST(1, LEAST(ceil(minutos / bloque_minutos), maximo_minutos / bloque_minutos))
-- cobrado = bloques * tarifa_bloque_centavos
-- reembolso = monto_reservado_centavos - cobrado
```

## 6. Datos semilla

| Zona | Tarifa/h | Bloque | Máximo | Gracia | Costo máximo |
| :--- | --: | :--- | --: | --: | --: |
| A — Centro Histórico (incluye 18 de Noviembre) | 50 ¢ | 30 min / 25 ¢ | 120 min | 15 min | 100 ¢ |
| B — Perímetro regulado | 25 ¢ | 60 min / 25 ¢ | 180 min | 15 min | 75 ¢ |

Tramos: los 11 tramos de la calle 18 de Noviembre entre Ramón Pinto y Juan José
Peña, todos de Zona A, con `capacidad_cajones` tomada del dataset KDD
(3,157 registros). El GeoJSON semilla se guarda en `database/seeds/tramos.geojson`.

## 7. Orden de migraciones

| Archivo | Contenido |
| :--- | :--- |
| `0001_extensiones.sql` | `postgis`, `pgcrypto`, `citext` |
| `0002_enums.sql` | Todos los tipos `ENUM` |
| `0003_catalogo.sql` | `zonas`, `tramos` + trigger de geocerca |
| `0004_usuarios.sql` | `usuarios`, `vehiculos`, `nfc_tags` |
| `0005_billetera.sql` | `billeteras`, `movimientos_billetera`, `ordenes_recarga`, `comprobantes_bancarios` |
| `0006_parqueo.sql` | `sesiones_parqueo`, `infracciones` |
| `0007_soporte.sql` | `claves_idempotencia`, `auditoria`, funciones |
| `0008_seeds.sql` | Zonas y tramos de Loja |

## 8. Trazabilidad con el contrato

| Endpoint | Tablas |
| :--- | :--- |
| `POST /parqueos` | `sesiones_parqueo`, `tramos`, `billeteras`, `movimientos_billetera` |
| `POST /parqueos/{id}/finalizar` | `sesiones_parqueo`, `billeteras`, `movimientos_billetera` |
| `POST /billetera/recargas` | `ordenes_recarga` |
| `POST /billetera/acreditaciones` | `comprobantes_bancarios`, `ordenes_recarga`, `billeteras`, `movimientos_billetera` |
| `GET /fiscalizacion/consulta` | `nfc_tags`, `vehiculos`, `sesiones_parqueo`, `tramos` |
| `POST /fiscalizacion/infracciones` | `infracciones`, `sesiones_parqueo` |
| `POST /vehiculos/{id}/nfc` | `nfc_tags`, `auditoria` |
