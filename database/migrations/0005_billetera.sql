-- TS-03 · 0005 — Billetera y recargas (MODELO_DATOS §3.4–3.7)
-- Orden de creación: movimientos_billetera referencia a ordenes_recarga y a
-- sesiones_parqueo; la FK a sesiones se agrega en 0006, cuando la tabla existe.
CREATE TABLE billeteras (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id     UUID        NOT NULL UNIQUE REFERENCES usuarios (id) ON DELETE RESTRICT,
  saldo_centavos BIGINT      NOT NULL DEFAULT 0 CHECK (saldo_centavos >= 0),
  actualizado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE ordenes_recarga (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id     UUID         NOT NULL REFERENCES usuarios (id) ON DELETE RESTRICT,
  codigo         VARCHAR(8)   NOT NULL UNIQUE CHECK (codigo ~ '^SIM-[A-Z0-9]{4}$'),
  monto_centavos BIGINT       NOT NULL CHECK (monto_centavos BETWEEN 100 AND 50000),
  estado         orden_estado NOT NULL DEFAULT 'PENDIENTE',
  creada_en      TIMESTAMPTZ  NOT NULL DEFAULT now(),
  expira_en      TIMESTAMPTZ  NOT NULL DEFAULT now() + interval '24 hours',
  pagada_en      TIMESTAMPTZ,
  CONSTRAINT ck_orden_pagada CHECK ((estado = 'PAGADA') = (pagada_en IS NOT NULL)),
  CONSTRAINT ck_orden_expira CHECK (expira_en > creada_en)
);

CREATE INDEX idx_ordenes_usuario_estado ON ordenes_recarga (usuario_id, estado);
-- Solo una orden PENDIENTE por usuario.
CREATE UNIQUE INDEX ux_orden_pendiente_por_usuario
  ON ordenes_recarga (usuario_id) WHERE estado = 'PENDIENTE';

CREATE TABLE comprobantes_bancarios (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  numero_comprobante VARCHAR(64)  NOT NULL UNIQUE,   -- RNF-02: 0 % doble acreditación
  mensaje_id         VARCHAR(255) NOT NULL UNIQUE,   -- no reprocesar el mismo correo
  banco              banco_enum   NOT NULL,
  remitente          TEXT         NOT NULL,
  asunto             TEXT,
  monto_centavos     BIGINT       NOT NULL CHECK (monto_centavos > 0),
  referencia         VARCHAR(64),
  orden_id           UUID REFERENCES ordenes_recarga (id) ON DELETE RESTRICT,
  recibido_en        TIMESTAMPTZ  NOT NULL,
  procesado_en       TIMESTAMPTZ,
  estado             comprobante_estado NOT NULL DEFAULT 'PENDIENTE',
  motivo_rechazo     TEXT
);

-- Una orden se paga con un único comprobante aplicado (relación 1─1 del ER).
CREATE UNIQUE INDEX ux_comprobante_aplicado_por_orden
  ON comprobantes_bancarios (orden_id) WHERE estado = 'APLICADO';

-- Libro mayor append-only.
CREATE TABLE movimientos_billetera (
  id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  billetera_id              UUID                NOT NULL REFERENCES billeteras (id) ON DELETE RESTRICT,
  tipo                      movimiento_tipo     NOT NULL,
  concepto                  movimiento_concepto NOT NULL,
  monto_centavos            BIGINT              NOT NULL CHECK (monto_centavos > 0),
  saldo_resultante_centavos BIGINT              NOT NULL CHECK (saldo_resultante_centavos >= 0),
  referencia                VARCHAR(64),
  sesion_id                 UUID,               -- FK en 0006
  orden_id                  UUID REFERENCES ordenes_recarga (id) ON DELETE RESTRICT,
  creado_en                 TIMESTAMPTZ         NOT NULL DEFAULT now()
);

CREATE INDEX idx_mov_billetera ON movimientos_billetera (billetera_id, creado_en DESC);

-- Sin UPDATE ni DELETE: los errores se corrigen con un movimiento REVERSO.
CREATE FUNCTION trg_solo_insercion() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'La tabla % es append-only: % no permitido', TG_TABLE_NAME, TG_OP
    USING ERRCODE = 'restrict_violation';
END;
$$;

CREATE TRIGGER movimientos_solo_insercion
  BEFORE UPDATE OR DELETE ON movimientos_billetera
  FOR EACH ROW EXECUTE FUNCTION trg_solo_insercion();
