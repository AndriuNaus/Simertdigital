-- TS-03 · docs/MODELO_DATOS.md §3.4–§3.7: billetera, libro mayor y recargas.
CREATE TABLE IF NOT EXISTS billeteras (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id     UUID        NOT NULL UNIQUE REFERENCES usuarios (id),
  saldo_centavos BIGINT      NOT NULL DEFAULT 0 CHECK (saldo_centavos >= 0),
  actualizado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS ordenes_recarga (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id     UUID         NOT NULL REFERENCES usuarios (id),
  codigo         VARCHAR(8)   NOT NULL UNIQUE CHECK (codigo ~ '^SIM-[A-Z0-9]{4}$'),
  monto_centavos BIGINT       NOT NULL CHECK (monto_centavos BETWEEN 100 AND 50000),
  estado         orden_estado NOT NULL DEFAULT 'PENDIENTE',
  expira_en      TIMESTAMPTZ  NOT NULL,
  creada_en      TIMESTAMPTZ  NOT NULL DEFAULT now(),
  pagada_en      TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_ordenes_usuario_estado
  ON ordenes_recarga (usuario_id, estado);
-- Solo una orden PENDIENTE por usuario.
CREATE UNIQUE INDEX IF NOT EXISTS ux_orden_pendiente_por_usuario
  ON ordenes_recarga (usuario_id) WHERE estado = 'PENDIENTE';

-- Libro mayor append-only. La FK a sesiones_parqueo se agrega en 0006.
CREATE TABLE IF NOT EXISTS movimientos_billetera (
  id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  billetera_id              UUID                NOT NULL REFERENCES billeteras (id),
  tipo                      movimiento_tipo     NOT NULL,
  concepto                  movimiento_concepto NOT NULL,
  monto_centavos            BIGINT NOT NULL CHECK (monto_centavos > 0),
  saldo_resultante_centavos BIGINT NOT NULL CHECK (saldo_resultante_centavos >= 0),
  referencia                VARCHAR(64),
  sesion_id                 UUID,
  orden_id                  UUID REFERENCES ordenes_recarga (id),
  creado_en                 TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- GET /billetera y /billetera/movimientos (más recientes primero).
CREATE INDEX IF NOT EXISTS idx_mov_billetera
  ON movimientos_billetera (billetera_id, creado_en DESC);

CREATE TABLE IF NOT EXISTS comprobantes_bancarios (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  numero_comprobante VARCHAR(64)  NOT NULL UNIQUE,   -- RNF-02
  mensaje_id         VARCHAR(255) NOT NULL UNIQUE,
  banco              banco_enum   NOT NULL,
  remitente          TEXT         NOT NULL,
  asunto             TEXT,
  monto_centavos     BIGINT       NOT NULL CHECK (monto_centavos > 0),
  referencia         VARCHAR(64),
  orden_id           UUID REFERENCES ordenes_recarga (id),
  recibido_en        TIMESTAMPTZ  NOT NULL,
  procesado_en       TIMESTAMPTZ,
  estado             comprobante_estado NOT NULL DEFAULT 'PENDIENTE',
  motivo_rechazo     TEXT
);
