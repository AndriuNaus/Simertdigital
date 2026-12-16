-- TS-19 · Resolución 33-A-2025 (Reglamento SIMERT) · docs/MODELO_DATOS.md §3.
-- Los valores nuevos de enums van en un archivo propio: PostgreSQL no deja usar
-- un valor agregado con ADD VALUE dentro de la misma transacción.
ALTER TYPE infraccion_estado ADD VALUE IF NOT EXISTS 'IMPUGNADA';
ALTER TYPE infraccion_estado ADD VALUE IF NOT EXISTS 'REMITIDA_COMISARIA';
ALTER TYPE movimiento_concepto ADD VALUE IF NOT EXISTS 'MULTA';

DO $$ BEGIN
  -- Art. 6 y 14: se notifica el exceso de tiempo y también no registrar la ocupación.
  CREATE TYPE infraccion_motivo AS ENUM ('EXCESO_TIEMPO', 'SIN_REGISTRO');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  -- Art. 14 num. 1 a 3: las tres fotografías obligatorias de la boleta.
  CREATE TYPE evidencia_tipo AS ENUM ('INCUMPLIMIENTO', 'VEHICULO', 'BOLETA_FIJADA');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  -- Art. 8-9 (salvoconducto por discapacidad) y Disp. Gral. Quinta (eléctricos).
  CREATE TYPE exoneracion_tipo AS ENUM ('NINGUNA', 'DISCAPACIDAD', 'ELECTRICO');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
