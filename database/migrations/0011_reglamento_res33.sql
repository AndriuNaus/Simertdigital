-- TS-19 · Resolución 33-A-2025 (Reglamento SIMERT) · docs/MODELO_DATOS.md §3.
-- Idempotente: se puede ejecutar en cada arranque.

-- 1. Fracciones de la tarjeta (Art. 12): $1,50 / 12 = 12,5 ¢ por fracción.
--    Zona A: 15 min por fracción; Zona B: 30 min. El precio por hora y el
--    máximo no cambian. `tarifa_bloque_centavos` queda como precio de una
--    fracción suelta redondeado (13 ¢); el total se calcula con la tarifa por
--    hora (ADR-0013).
UPDATE zonas SET bloque_minutos = 15, tarifa_bloque_centavos = 13
WHERE codigo = 'A' AND bloque_minutos <> 15;
UPDATE zonas SET bloque_minutos = 30, tarifa_bloque_centavos = 13
WHERE codigo = 'B' AND bloque_minutos <> 30;

-- 2. Exoneraciones por vehículo (Art. 8, 9 y Disp. Gral. Quinta).
ALTER TABLE vehiculos
  ADD COLUMN IF NOT EXISTS exoneracion exoneracion_tipo NOT NULL DEFAULT 'NINGUNA',
  ADD COLUMN IF NOT EXISTS salvoconducto_codigo VARCHAR(30),
  ADD COLUMN IF NOT EXISTS beneficiario VARCHAR(160),
  ADD COLUMN IF NOT EXISTS exoneracion_vigente_hasta DATE;

DO $$ BEGIN
  ALTER TABLE vehiculos ADD CONSTRAINT ck_vehiculo_exoneracion CHECK (
    (exoneracion = 'NINGUNA' AND salvoconducto_codigo IS NULL
      AND beneficiario IS NULL AND exoneracion_vigente_hasta IS NULL)
    OR (exoneracion = 'DISCAPACIDAD' AND salvoconducto_codigo IS NOT NULL
      AND beneficiario IS NOT NULL)
    OR exoneracion = 'ELECTRICO'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 3. Sesiones: snapshot de la tarifa por hora y de la exoneración aplicada.
ALTER TABLE sesiones_parqueo
  ADD COLUMN IF NOT EXISTS tarifa_hora_centavos SMALLINT,
  ADD COLUMN IF NOT EXISTS exoneracion exoneracion_tipo NOT NULL DEFAULT 'NINGUNA';
UPDATE sesiones_parqueo
SET tarifa_hora_centavos = tarifa_bloque_centavos * 60 / bloque_minutos
WHERE tarifa_hora_centavos IS NULL;
ALTER TABLE sesiones_parqueo ALTER COLUMN tarifa_hora_centavos SET NOT NULL;

-- Una sesión exonerada reserva 0 ¢ (antes el CHECK exigía > 0).
ALTER TABLE sesiones_parqueo
  DROP CONSTRAINT IF EXISTS sesiones_parqueo_monto_reservado_centavos_check;
DO $$ BEGIN
  ALTER TABLE sesiones_parqueo ADD CONSTRAINT ck_sesion_reserva CHECK (
    monto_reservado_centavos >= 0
    AND ((exoneracion = 'NINGUNA') = (monto_reservado_centavos > 0))
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 4. Infracciones: sin sesión, por placa, con número de boleta y plazos.
ALTER TABLE infracciones
  ADD COLUMN IF NOT EXISTS placa VARCHAR(8),
  ADD COLUMN IF NOT EXISTS motivo infraccion_motivo NOT NULL DEFAULT 'EXCESO_TIEMPO',
  ADD COLUMN IF NOT EXISTS numero_boleta BIGINT GENERATED ALWAYS AS IDENTITY,
  ADD COLUMN IF NOT EXISTS vence_plazo_en TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS pagada_en TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS motivo_estado TEXT;

UPDATE infracciones i SET placa = v.placa
FROM vehiculos v WHERE v.id = i.vehiculo_id AND i.placa IS NULL;
-- Filas anteriores a TS-19: 14 días calendario cubren 10 días hábiles.
UPDATE infracciones SET vence_plazo_en = creada_en + interval '14 days'
WHERE vence_plazo_en IS NULL;

ALTER TABLE infracciones
  ALTER COLUMN placa SET NOT NULL,
  ALTER COLUMN vence_plazo_en SET NOT NULL,
  ALTER COLUMN sesion_id DROP NOT NULL,
  ALTER COLUMN vehiculo_id DROP NOT NULL;

ALTER TABLE infracciones
  DROP CONSTRAINT IF EXISTS infracciones_minutos_excedidos_check;
DO $$ BEGIN
  ALTER TABLE infracciones ADD CONSTRAINT ck_infraccion_motivo CHECK (
    (motivo = 'EXCESO_TIEMPO' AND sesion_id IS NOT NULL AND minutos_excedidos >= 16)
    OR (motivo = 'SIN_REGISTRO' AND minutos_excedidos = 0)
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  ALTER TABLE infracciones ADD CONSTRAINT ck_infraccion_placa
    CHECK (placa = upper(placa));
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  ALTER TABLE infracciones ADD CONSTRAINT ck_infraccion_pagada
    CHECK ((estado = 'PAGADA') = (pagada_en IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE UNIQUE INDEX IF NOT EXISTS ux_infracciones_numero_boleta
  ON infracciones (numero_boleta);
-- Art. 11: consulta de notificaciones por placa desde la app.
CREATE INDEX IF NOT EXISTS idx_infracciones_placa
  ON infracciones (placa, creada_en DESC);

-- 5. Tres fotos por boleta (Art. 14).
CREATE TABLE IF NOT EXISTS evidencias_infraccion (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  infraccion_id UUID           NOT NULL REFERENCES infracciones (id),
  tipo          evidencia_tipo NOT NULL,
  ruta          TEXT           NOT NULL,
  creada_en     TIMESTAMPTZ    NOT NULL DEFAULT now(),
  CONSTRAINT ux_evidencia_por_tipo UNIQUE (infraccion_id, tipo)
);

-- La foto única de v1.2.0 pasa a ser la foto del incumplimiento.
INSERT INTO evidencias_infraccion (infraccion_id, tipo, ruta, creada_en)
SELECT id, 'INCUMPLIMIENTO', evidencia_ruta, creada_en
FROM infracciones WHERE evidencia_ruta IS NOT NULL
ON CONFLICT (infraccion_id, tipo) DO NOTHING;

-- 6. Pago voluntario desde la billetera (Art. 16).
ALTER TABLE movimientos_billetera
  ADD COLUMN IF NOT EXISTS infraccion_id UUID REFERENCES infracciones (id);
