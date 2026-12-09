-- TS-03 · 0003 — Catálogo: zonas y tramos (MODELO_DATOS §3.8–3.9)
CREATE TABLE zonas (
  id                     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  codigo                 CHAR(1)     NOT NULL UNIQUE CHECK (codigo IN ('A', 'B')),
  nombre                 VARCHAR(60) NOT NULL,
  tarifa_hora_centavos   SMALLINT    NOT NULL CHECK (tarifa_hora_centavos > 0),
  tarifa_bloque_centavos SMALLINT    NOT NULL CHECK (tarifa_bloque_centavos > 0),
  bloque_minutos         SMALLINT    NOT NULL CHECK (bloque_minutos > 0),
  maximo_minutos         SMALLINT    NOT NULL CHECK (maximo_minutos > 0),
  gracia_minutos         SMALLINT    NOT NULL DEFAULT 15 CHECK (gracia_minutos >= 0),
  CONSTRAINT ck_zonas_maximo_multiplo CHECK (maximo_minutos % bloque_minutos = 0)
);

CREATE TABLE tramos (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  zona_id           UUID         NOT NULL REFERENCES zonas (id) ON DELETE RESTRICT,
  nombre            VARCHAR(120) NOT NULL UNIQUE,
  desde_calle       VARCHAR(120),
  hasta_calle       VARCHAR(120),
  capacidad_cajones SMALLINT     NOT NULL CHECK (capacidad_cajones > 0),
  longitud_m        NUMERIC(8,2),
  geom              GEOMETRY(LineString, 4326) NOT NULL,
  -- La genera el trigger; el DEFAULT evita que NOT NULL falle antes de que corra.
  geocerca          GEOMETRY(Polygon, 4326)    NOT NULL DEFAULT 'POLYGON EMPTY'::geometry
);

CREATE INDEX idx_tramos_zona     ON tramos (zona_id);
CREATE INDEX idx_tramos_geom     ON tramos USING GIST (geom);
CREATE INDEX idx_tramos_geocerca ON tramos USING GIST (geocerca);

-- La geocerca (buffer de 15 m) se deriva del eje para que nunca quede desalineada.
CREATE FUNCTION trg_tramos_geocerca() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.geocerca := ST_SetSRID(ST_Buffer(NEW.geom::geography, 15)::geometry, 4326);
  IF NEW.longitud_m IS NULL THEN
    NEW.longitud_m := round(ST_Length(NEW.geom::geography)::numeric, 2);
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER tramos_geocerca
  BEFORE INSERT OR UPDATE OF geom ON tramos
  FOR EACH ROW EXECUTE FUNCTION trg_tramos_geocerca();
