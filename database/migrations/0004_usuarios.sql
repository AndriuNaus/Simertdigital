-- TS-03 · docs/MODELO_DATOS.md §3.1–§3.3: identidad, vehículos y stickers NFC.
CREATE TABLE IF NOT EXISTS usuarios (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  identificacion  VARCHAR(13) NOT NULL UNIQUE CHECK (identificacion ~ '^[0-9]+$'),
  nombres         VARCHAR(80) NOT NULL,
  apellidos       VARCHAR(80) NOT NULL,
  email           CITEXT UNIQUE,
  contrasena_hash TEXT        NOT NULL,
  rol             rol_usuario NOT NULL,
  activo          BOOLEAN     NOT NULL DEFAULT true,
  creado_en       TIMESTAMPTZ NOT NULL DEFAULT now(),
  actualizado_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS vehiculos (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id UUID        NOT NULL REFERENCES usuarios (id) ON DELETE RESTRICT,
  placa      VARCHAR(8)  NOT NULL UNIQUE CHECK (placa = upper(placa)),
  marca      VARCHAR(60) NOT NULL,
  modelo     VARCHAR(60) NOT NULL,
  anio       SMALLINT CHECK (anio BETWEEN 1950 AND 2100),
  color      VARCHAR(30),
  creado_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- GET /vehiculos lista por conductor.
CREATE INDEX IF NOT EXISTS idx_vehiculos_usuario ON vehiculos (usuario_id);

CREATE TABLE IF NOT EXISTS nfc_tags (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  vehiculo_id       UUID        NOT NULL REFERENCES vehiculos (id),
  uid               VARCHAR(32) NOT NULL,
  codigo_impreso    VARCHAR(12) NOT NULL
    CHECK (codigo_impreso ~ '^LJ-[A-Z0-9]{4}-[A-Z0-9]{4}$'),
  estado            nfc_estado  NOT NULL DEFAULT 'ACTIVO',
  vinculado_en      TIMESTAMPTZ NOT NULL DEFAULT now(),
  revocado_en       TIMESTAMPTZ,
  revocado_por      UUID REFERENCES usuarios (id),
  motivo_revocacion TEXT,
  CONSTRAINT ck_nfc_revocacion CHECK ((estado = 'REVOCADO') = (revocado_en IS NOT NULL))
);

-- Un solo sticker activo por vehículo y un UID no reutilizable (RF-01 / RF-05).
CREATE UNIQUE INDEX IF NOT EXISTS ux_nfc_vehiculo_activo
  ON nfc_tags (vehiculo_id) WHERE estado = 'ACTIVO';
CREATE UNIQUE INDEX IF NOT EXISTS ux_nfc_uid_activo
  ON nfc_tags (uid) WHERE estado = 'ACTIVO';
-- Búsqueda manual del controlador por código impreso (RF-04).
CREATE UNIQUE INDEX IF NOT EXISTS ux_nfc_codigo_activo
  ON nfc_tags (codigo_impreso) WHERE estado = 'ACTIVO';
