-- TS-03 · docs/MODELO_DATOS.md §3.12, §3.13 y §4: idempotencia, auditoría y
-- funciones de estados derivados.
CREATE TABLE IF NOT EXISTS claves_idempotencia (
  endpoint         VARCHAR(120) NOT NULL,
  clave            UUID         NOT NULL,
  huella_solicitud CHAR(64)     NOT NULL,
  codigo_estado    SMALLINT     NOT NULL,
  respuesta        JSONB        NOT NULL,
  creada_en        TIMESTAMPTZ  NOT NULL DEFAULT now(),
  expira_en        TIMESTAMPTZ  NOT NULL,
  PRIMARY KEY (endpoint, clave)
);

-- Limpieza de claves vencidas (retención 24 h).
CREATE INDEX IF NOT EXISTS idx_idempotencia_expira ON claves_idempotencia (expira_en);

CREATE TABLE IF NOT EXISTS auditoria (
  id         BIGSERIAL PRIMARY KEY,
  actor_id   UUID REFERENCES usuarios (id),
  accion     VARCHAR(60) NOT NULL,
  entidad    VARCHAR(60) NOT NULL,
  entidad_id TEXT,
  datos      JSONB,
  creado_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Historial de un registro concreto.
CREATE INDEX IF NOT EXISTS idx_auditoria_entidad ON auditoria (entidad, entidad_id);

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
