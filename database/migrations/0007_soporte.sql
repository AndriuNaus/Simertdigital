-- TS-03 · 0007 — Soporte y funciones (MODELO_DATOS §3.12–3.13 y §4)
CREATE TABLE claves_idempotencia (
  endpoint         VARCHAR(120) NOT NULL,
  clave            UUID         NOT NULL,
  huella_solicitud CHAR(64)     NOT NULL,
  codigo_estado    SMALLINT     NOT NULL,
  respuesta        JSONB        NOT NULL,
  creada_en        TIMESTAMPTZ  NOT NULL DEFAULT now(),
  expira_en        TIMESTAMPTZ  NOT NULL DEFAULT now() + interval '24 hours',
  PRIMARY KEY (endpoint, clave)
);

CREATE INDEX idx_idempotencia_expira ON claves_idempotencia (expira_en);

CREATE TABLE auditoria (
  id         BIGSERIAL PRIMARY KEY,
  actor_id   UUID REFERENCES usuarios (id) ON DELETE RESTRICT,  -- NULL = proceso
  accion     VARCHAR(60) NOT NULL,
  entidad    VARCHAR(60) NOT NULL,
  entidad_id TEXT        NOT NULL,
  datos      JSONB,
  creado_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_auditoria_entidad ON auditoria (entidad, entidad_id);

CREATE TRIGGER auditoria_solo_insercion
  BEFORE UPDATE OR DELETE ON auditoria
  FOR EACH ROW EXECUTE FUNCTION trg_solo_insercion();

-- Sanción sugerida según minutos excedidos (Ordenanza 050-2022).
CREATE FUNCTION sugerir_infraccion(p_minutos_excedidos INTEGER)
RETURNS TABLE (monto_centavos INTEGER, cepo BOOLEAN, grua BOOLEAN)
LANGUAGE sql IMMUTABLE AS $$
  SELECT t.monto, t.cepo, t.grua FROM (VALUES
    ( 16,  30,  300, false, false),   -- 16 a 30 min
    ( 31,  60,  500, true,  false),   -- 31 a 60 min
    ( 61, 120, 1000, true,  false),   -- 61 a 120 min
    (121, 2147483647, 4000, true, true)  -- más de 120 min
  ) AS t(desde, hasta, monto, cepo, grua)
  WHERE p_minutos_excedidos BETWEEN t.desde AND t.hasta;
$$;

-- Liquidación al finalizar (MODELO_DATOS §5): bloques usados, mínimo 1, tope el máximo.
CREATE FUNCTION liquidar_sesion(p_sesion sesiones_parqueo, p_fin TIMESTAMPTZ DEFAULT now())
RETURNS TABLE (monto_cobrado_centavos INTEGER, reembolso_centavos INTEGER)
LANGUAGE sql STABLE AS $$
  WITH c AS (
    SELECT GREATEST(1, LEAST(
             ceil(ceil(extract(epoch FROM (p_fin - p_sesion.inicio_en)) / 60.0)
                  / p_sesion.bloque_minutos)::int,
             p_sesion.maximo_minutos / p_sesion.bloque_minutos
           )) * p_sesion.tarifa_bloque_centavos AS cobrado
  )
  SELECT c.cobrado, p_sesion.monto_reservado_centavos - c.cobrado FROM c;
$$;
-- estado_fiscal(...) usa el tipo estado_fiscal y se define en 0009.
