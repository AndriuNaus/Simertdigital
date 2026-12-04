-- TS-03 · docs/MODELO_DATOS.md §3.10–§3.11: sesiones de parqueo e infracciones.
CREATE TABLE IF NOT EXISTS sesiones_parqueo (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  vehiculo_id              UUID          NOT NULL REFERENCES vehiculos (id),
  tramo_id                 UUID          NOT NULL REFERENCES tramos (id),
  estado                   sesion_estado NOT NULL DEFAULT 'ACTIVA',
  inicio_en                TIMESTAMPTZ   NOT NULL DEFAULT now(),
  vence_en                 TIMESTAMPTZ   NOT NULL,
  fin_en                   TIMESTAMPTZ,
  tarifa_bloque_centavos   SMALLINT      NOT NULL,
  bloque_minutos           SMALLINT      NOT NULL,
  maximo_minutos           SMALLINT      NOT NULL,
  monto_reservado_centavos INTEGER       NOT NULL CHECK (monto_reservado_centavos > 0),
  monto_cobrado_centavos   INTEGER CHECK (monto_cobrado_centavos >= 0),
  reembolso_centavos       INTEGER CHECK (reembolso_centavos >= 0),
  latitud                  NUMERIC(9, 6),
  longitud                 NUMERIC(9, 6),
  idempotency_key          UUID          NOT NULL UNIQUE,
  creada_en                TIMESTAMPTZ   NOT NULL DEFAULT now(),
  CONSTRAINT ck_sesion_vence CHECK (vence_en > inicio_en),
  CONSTRAINT ck_sesion_fin CHECK (fin_en IS NULL OR fin_en >= inicio_en)
);

-- RF-05: una sola sesión ACTIVA por vehículo, garantizado por la base.
CREATE UNIQUE INDEX IF NOT EXISTS ux_sesion_activa_por_vehiculo
  ON sesiones_parqueo (vehiculo_id) WHERE estado = 'ACTIVA';
-- Sesión vigente y fiscalización por vehículo.
CREATE INDEX IF NOT EXISTS idx_sesiones_vehiculo
  ON sesiones_parqueo (vehiculo_id, inicio_en DESC);

-- FK diferida desde 0005 (movimientos de parqueo y reembolso).
DO $$ BEGIN
  ALTER TABLE movimientos_billetera
    ADD CONSTRAINT fk_mov_sesion FOREIGN KEY (sesion_id)
    REFERENCES sesiones_parqueo (id);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE TABLE IF NOT EXISTS infracciones (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sesion_id         UUID    NOT NULL REFERENCES sesiones_parqueo (id),
  vehiculo_id       UUID    NOT NULL REFERENCES vehiculos (id),
  controlador_id    UUID    NOT NULL REFERENCES usuarios (id),
  minutos_excedidos INTEGER NOT NULL CHECK (minutos_excedidos >= 16),
  monto_centavos    INTEGER NOT NULL,
  cepo              BOOLEAN NOT NULL DEFAULT false,
  grua              BOOLEAN NOT NULL DEFAULT false,
  estado            infraccion_estado NOT NULL DEFAULT 'REGISTRADA',
  observacion       TEXT,
  evidencia_ruta    TEXT,
  creada_en         TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Infracción duplicada por sesión (POST /fiscalizacion/infracciones).
CREATE INDEX IF NOT EXISTS idx_infracciones_sesion ON infracciones (sesion_id);
-- GET /fiscalizacion/infracciones del controlador, más recientes primero.
CREATE INDEX IF NOT EXISTS idx_infracciones_controlador
  ON infracciones (controlador_id, creada_en DESC);
