-- TS-03 · docs/MODELO_DATOS.md §3: tipos ENUM, espejo de los enum del OpenAPI.
-- CREATE TYPE no admite IF NOT EXISTS: se ignora el error de duplicado para que
-- la migración pueda ejecutarse varias veces.
DO $$ BEGIN
  CREATE TYPE rol_usuario AS ENUM ('CONDUCTOR', 'CONTROLADOR', 'ADMIN', 'SERVICIO');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE nfc_estado AS ENUM ('ACTIVO', 'REVOCADO');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE movimiento_tipo AS ENUM ('CREDITO', 'DEBITO');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE movimiento_concepto AS ENUM
    ('RECARGA', 'PARQUEO', 'REEMBOLSO', 'AJUSTE', 'REVERSO');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE orden_estado AS ENUM ('PENDIENTE', 'PAGADA', 'EXPIRADA', 'ANULADA');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE banco_enum AS ENUM ('BANCO_DE_LOJA', 'PICHINCHA', 'GUAYAQUIL');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE comprobante_estado AS ENUM
    ('PENDIENTE', 'APLICADO', 'RECHAZADO', 'DUPLICADO');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE sesion_estado AS ENUM ('ACTIVA', 'FINALIZADA', 'EXPIRADA');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE infraccion_estado AS ENUM ('REGISTRADA', 'PAGADA', 'ANULADA');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
