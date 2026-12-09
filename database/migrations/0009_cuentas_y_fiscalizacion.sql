-- TS-03 · 0009 — Cuentas y fiscalización (MODELO_DATOS §3.14–3.16, contrato v1.1.0)
-- nfc_tags.codigo_impreso e infracciones.evidencia_ruta ya se crearon en 0004/0006.
CREATE TYPE metodo_consulta AS ENUM ('NFC', 'CODIGO', 'PLACA');
CREATE TYPE estado_fiscal   AS ENUM ('ACTIVO', 'EN_GRACIA', 'VENCIDO', 'SIN_SESION');

CREATE TABLE recuperaciones_contrasena (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id UUID        NOT NULL REFERENCES usuarios (id) ON DELETE RESTRICT,
  token_hash CHAR(64)    NOT NULL UNIQUE,  -- SHA-256; el token en claro nunca se guarda
  creada_en  TIMESTAMPTZ NOT NULL DEFAULT now(),
  expira_en  TIMESTAMPTZ NOT NULL DEFAULT now() + interval '30 minutes',
  usado_en   TIMESTAMPTZ
);

CREATE INDEX idx_recuperaciones_usuario ON recuperaciones_contrasena (usuario_id, creada_en DESC);

CREATE TABLE turnos_controlador (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  controlador_id UUID        NOT NULL REFERENCES usuarios (id) ON DELETE RESTRICT,
  zona_id        UUID        NOT NULL REFERENCES zonas (id) ON DELETE RESTRICT,
  inicio_en      TIMESTAMPTZ NOT NULL,
  fin_en         TIMESTAMPTZ NOT NULL,
  creado_en      TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT ck_turno_rango CHECK (fin_en > inicio_en),
  -- Un controlador no puede tener dos turnos que se crucen.
  CONSTRAINT ex_turno_sin_cruce EXCLUDE USING GIST (
    controlador_id WITH =, tstzrange(inicio_en, fin_en) WITH &&)
);

-- El dueño de un turno debe tener rol CONTROLADOR (un CHECK no puede mirar otra tabla).
CREATE FUNCTION trg_turno_rol_controlador() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM usuarios
                 WHERE id = NEW.controlador_id AND rol = 'CONTROLADOR') THEN
    RAISE EXCEPTION 'El usuario % no tiene rol CONTROLADOR', NEW.controlador_id
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER turnos_rol_controlador
  BEFORE INSERT OR UPDATE OF controlador_id ON turnos_controlador
  FOR EACH ROW EXECUTE FUNCTION trg_turno_rol_controlador();

CREATE TABLE verificaciones (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  controlador_id UUID            NOT NULL REFERENCES usuarios (id) ON DELETE RESTRICT,
  vehiculo_id    UUID            NOT NULL REFERENCES vehiculos (id) ON DELETE RESTRICT,
  sesion_id      UUID REFERENCES sesiones_parqueo (id) ON DELETE RESTRICT,
  metodo         metodo_consulta NOT NULL,
  estado_fiscal  estado_fiscal   NOT NULL,
  creada_en      TIMESTAMPTZ     NOT NULL DEFAULT now()
);

CREATE INDEX idx_verificaciones_controlador ON verificaciones (controlador_id, creada_en DESC);

CREATE TRIGGER verificaciones_solo_insercion
  BEFORE UPDATE OR DELETE ON verificaciones
  FOR EACH ROW EXECUTE FUNCTION trg_solo_insercion();

-- Estado fiscal derivado (no se almacena), con el reloj del servidor y la gracia
-- de la zona del tramo. Si el vehículo no tiene sesión, la API responde SIN_SESION.
CREATE FUNCTION estado_fiscal(p_sesion sesiones_parqueo, p_ahora TIMESTAMPTZ DEFAULT now())
RETURNS estado_fiscal LANGUAGE sql STABLE AS $$
  SELECT (CASE
    WHEN p_sesion.estado = 'FINALIZADA' THEN 'SIN_SESION'
    WHEN p_ahora < p_sesion.vence_en THEN 'ACTIVO'
    WHEN p_ahora < p_sesion.vence_en + make_interval(mins => z.gracia_minutos) THEN 'EN_GRACIA'
    ELSE 'VENCIDO'
  END)::estado_fiscal
  FROM tramos t JOIN zonas z ON z.id = t.zona_id
  WHERE t.id = p_sesion.tramo_id;
$$;
