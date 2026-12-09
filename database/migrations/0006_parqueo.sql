-- TS-03 · 0006 — Parqueo e infracciones (MODELO_DATOS §3.10–3.11)
-- Incluye infracciones.evidencia_ruta (listado en 0009 del modelo, fusionado aquí).
CREATE TABLE sesiones_parqueo (
  id                       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  vehiculo_id              UUID          NOT NULL REFERENCES vehiculos (id) ON DELETE RESTRICT,
  tramo_id                 UUID          NOT NULL REFERENCES tramos (id) ON DELETE RESTRICT,
  estado                   sesion_estado NOT NULL DEFAULT 'ACTIVA',
  inicio_en                TIMESTAMPTZ   NOT NULL DEFAULT now(),   -- reloj del servidor
  vence_en                 TIMESTAMPTZ   NOT NULL,
  fin_en                   TIMESTAMPTZ,
  tarifa_bloque_centavos   SMALLINT      NOT NULL CHECK (tarifa_bloque_centavos > 0),
  bloque_minutos           SMALLINT      NOT NULL CHECK (bloque_minutos > 0),
  maximo_minutos           SMALLINT      NOT NULL CHECK (maximo_minutos > 0),
  monto_reservado_centavos INTEGER       NOT NULL CHECK (monto_reservado_centavos > 0),
  monto_cobrado_centavos   INTEGER       CHECK (monto_cobrado_centavos >= 0),
  reembolso_centavos       INTEGER       CHECK (reembolso_centavos >= 0),
  latitud                  NUMERIC(9,6)  NOT NULL CHECK (latitud BETWEEN -90 AND 90),
  longitud                 NUMERIC(9,6)  NOT NULL CHECK (longitud BETWEEN -180 AND 180),
  idempotency_key          UUID          NOT NULL UNIQUE,
  creada_en                TIMESTAMPTZ   NOT NULL DEFAULT now(),
  CONSTRAINT ck_sesion_vence CHECK (vence_en > inicio_en),
  CONSTRAINT ck_sesion_fin   CHECK (fin_en IS NULL OR fin_en >= inicio_en),
  -- Una sesión cerrada tiene fin y liquidación; una ACTIVA todavía no.
  CONSTRAINT ck_sesion_liquidacion CHECK (
    (estado = 'ACTIVA') = (fin_en IS NULL)
    AND (estado = 'ACTIVA') = (monto_cobrado_centavos IS NULL)
  ),
  CONSTRAINT ck_sesion_cuadre CHECK (
    monto_cobrado_centavos IS NULL
    OR monto_cobrado_centavos + coalesce(reembolso_centavos, 0) = monto_reservado_centavos
  )
);

-- RF-05: una sola sesión ACTIVA por vehículo, garantizado por la base.
CREATE UNIQUE INDEX ux_sesion_activa_por_vehiculo
  ON sesiones_parqueo (vehiculo_id) WHERE estado = 'ACTIVA';
CREATE INDEX idx_sesiones_vehiculo ON sesiones_parqueo (vehiculo_id, inicio_en DESC);
CREATE INDEX idx_sesiones_tramo    ON sesiones_parqueo (tramo_id, inicio_en DESC);

-- FK pendiente desde 0005.
ALTER TABLE movimientos_billetera
  ADD CONSTRAINT movimientos_billetera_sesion_id_fkey
  FOREIGN KEY (sesion_id) REFERENCES sesiones_parqueo (id) ON DELETE RESTRICT;

CREATE TABLE infracciones (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sesion_id         UUID              NOT NULL REFERENCES sesiones_parqueo (id) ON DELETE RESTRICT,
  vehiculo_id       UUID              NOT NULL REFERENCES vehiculos (id) ON DELETE RESTRICT,
  controlador_id    UUID              NOT NULL REFERENCES usuarios (id) ON DELETE RESTRICT,
  minutos_excedidos INTEGER           NOT NULL CHECK (minutos_excedidos >= 16),
  monto_centavos    INTEGER           NOT NULL CHECK (monto_centavos > 0),
  cepo              BOOLEAN           NOT NULL DEFAULT false,
  grua              BOOLEAN           NOT NULL DEFAULT false,
  estado            infraccion_estado NOT NULL DEFAULT 'REGISTRADA',
  observacion       TEXT,
  evidencia_ruta    TEXT,
  creada_en         TIMESTAMPTZ       NOT NULL DEFAULT now()
);

CREATE INDEX idx_infracciones_sesion      ON infracciones (sesion_id);
CREATE INDEX idx_infracciones_controlador ON infracciones (controlador_id, creada_en DESC);
