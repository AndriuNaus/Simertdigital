-- TS-03 · docs/MODELO_DATOS.md §3.14–§3.16 (contrato v1.1.0).
-- `nfc_tags.codigo_impreso` e `infracciones.evidencia_ruta` ya se crean en 0004
-- y 0006 (MODELO_DATOS.md §7 permite fusionarlas); aquí van las 3 tablas nuevas.
DO $$ BEGIN
  CREATE TYPE metodo_consulta AS ENUM ('NFC', 'CODIGO', 'PLACA');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE estado_fiscal AS ENUM ('ACTIVO', 'EN_GRACIA', 'VENCIDO', 'SIN_SESION');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE TABLE IF NOT EXISTS recuperaciones_contrasena (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id UUID        NOT NULL REFERENCES usuarios (id),
  token_hash CHAR(64)    NOT NULL UNIQUE,
  expira_en  TIMESTAMPTZ NOT NULL,
  usado_en   TIMESTAMPTZ,
  creada_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Últimas solicitudes del usuario (invalidar anteriores, límite de envíos).
CREATE INDEX IF NOT EXISTS idx_recuperaciones_usuario
  ON recuperaciones_contrasena (usuario_id, creada_en DESC);

CREATE TABLE IF NOT EXISTS turnos_controlador (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  controlador_id UUID        NOT NULL REFERENCES usuarios (id),
  zona_id        UUID        NOT NULL REFERENCES zonas (id),
  inicio_en      TIMESTAMPTZ NOT NULL,
  fin_en         TIMESTAMPTZ NOT NULL,
  creado_en      TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT ck_turno_fin CHECK (fin_en > inicio_en)
);

-- Un controlador no puede tener dos turnos que se crucen.
DO $$ BEGIN
  ALTER TABLE turnos_controlador ADD CONSTRAINT ex_turno_sin_cruce
    EXCLUDE USING GIST (controlador_id WITH =, tstzrange(inicio_en, fin_en) WITH &&);
EXCEPTION WHEN duplicate_object OR duplicate_table THEN NULL; END $$;

-- "El usuario debe tener rol CONTROLADOR" (§3.15). Un CHECK no puede leer otra
-- tabla, así que lo valida el script de semilla de turnos.

CREATE TABLE IF NOT EXISTS verificaciones (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  controlador_id UUID            NOT NULL REFERENCES usuarios (id),
  vehiculo_id    UUID            NOT NULL REFERENCES vehiculos (id),
  sesion_id      UUID REFERENCES sesiones_parqueo (id),
  metodo         metodo_consulta NOT NULL,
  estado_fiscal  estado_fiscal   NOT NULL,
  creada_en      TIMESTAMPTZ     NOT NULL DEFAULT now()
);

-- Resumen del turno y lista "Últimas verificaciones" del controlador.
CREATE INDEX IF NOT EXISTS idx_verificaciones_controlador
  ON verificaciones (controlador_id, creada_en DESC);
