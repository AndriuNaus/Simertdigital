-- TS-03 · docs/MODELO_DATOS.md §3.8 y §3.9: zonas tarifarias y tramos (PostGIS).
CREATE TABLE IF NOT EXISTS zonas (
  id                     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  codigo                 CHAR(1)     NOT NULL UNIQUE CHECK (codigo IN ('A', 'B')),
  nombre                 VARCHAR(60) NOT NULL,
  tarifa_hora_centavos   SMALLINT    NOT NULL CHECK (tarifa_hora_centavos > 0),
  tarifa_bloque_centavos SMALLINT    NOT NULL CHECK (tarifa_bloque_centavos > 0),
  bloque_minutos         SMALLINT    NOT NULL CHECK (bloque_minutos > 0),
  maximo_minutos         SMALLINT    NOT NULL,
  gracia_minutos         SMALLINT    NOT NULL DEFAULT 15,
  CONSTRAINT ck_zonas_maximo_multiplo CHECK (maximo_minutos % bloque_minutos = 0)
);

CREATE TABLE IF NOT EXISTS tramos (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  zona_id           UUID         NOT NULL REFERENCES zonas (id),
  nombre            VARCHAR(120) NOT NULL,
  desde_calle       VARCHAR(120),
  hasta_calle       VARCHAR(120),
  capacidad_cajones SMALLINT     NOT NULL CHECK (capacidad_cajones > 0),
  longitud_m        NUMERIC(8, 2),
  geom              GEOMETRY(LineString, 4326) NOT NULL,
  geocerca          GEOMETRY(Polygon, 4326)    NOT NULL
);

-- Validación de geocerca (ST_DWithin sobre geom) y respuesta de /zonas/{c}/tramos.
CREATE INDEX IF NOT EXISTS idx_tramos_geom     ON tramos USING GIST (geom);
CREATE INDEX IF NOT EXISTS idx_tramos_geocerca ON tramos USING GIST (geocerca);
-- GET /zonas/{zona_codigo}/tramos filtra por zona.
CREATE INDEX IF NOT EXISTS idx_tramos_zona ON tramos (zona_id);

-- La geocerca se genera desde el eje para que nunca quede desalineada (ADR-0003).
CREATE OR REPLACE FUNCTION trg_tramos_geocerca() RETURNS trigger AS $$
BEGIN
  NEW.geocerca := ST_Buffer(NEW.geom::geography, 15)::geometry;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tramos_geocerca ON tramos;
CREATE TRIGGER tramos_geocerca
  BEFORE INSERT OR UPDATE OF geom ON tramos
  FOR EACH ROW EXECUTE FUNCTION trg_tramos_geocerca();
