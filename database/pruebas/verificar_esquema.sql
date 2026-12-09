-- TS-03 — Verificación del esquema. No deja datos: todo termina en ROLLBACK.
--   docker compose exec -T db psql -U simert -d simert -v ON_ERROR_STOP=1 < database/pruebas/verificar_esquema.sql
-- Si una regla no se cumple, el script se detiene con "FALLA: ...".
\set QUIET on
\o /dev/null
BEGIN;

-- Ejecuta una sentencia que DEBE fallar con el código SQLSTATE indicado.
CREATE FUNCTION pg_temp.debe_fallar(p_sql TEXT, p_estado TEXT, p_regla TEXT) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  BEGIN
    EXECUTE p_sql;
  EXCEPTION WHEN OTHERS THEN
    IF SQLSTATE <> p_estado THEN
      RAISE EXCEPTION 'FALLA: % (esperado %, obtenido % — %)', p_regla, p_estado, SQLSTATE, SQLERRM;
    END IF;
    RAISE NOTICE 'ok  %', p_regla;
    RETURN;
  END;
  RAISE EXCEPTION 'FALLA: % (la sentencia no fue rechazada)', p_regla;
END;
$$;

CREATE FUNCTION pg_temp.afirmar(p_cond BOOLEAN, p_regla TEXT) RETURNS void
LANGUAGE plpgsql AS $$
BEGIN
  IF p_cond IS NOT TRUE THEN RAISE EXCEPTION 'FALLA: %', p_regla; END IF;
  RAISE NOTICE 'ok  %', p_regla;
END;
$$;

-- Estructura y semillas --------------------------------------------------------
SELECT pg_temp.afirmar(
  (SELECT count(*) FROM information_schema.tables
   WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
     AND table_name <> 'spatial_ref_sys') = 16,
  'existen exactamente las 16 tablas del modelo');
SELECT pg_temp.afirmar((SELECT count(*) FROM tramos) = 11, '11 tramos sembrados');
SELECT pg_temp.afirmar(
  (SELECT bool_and(z.codigo = 'A') FROM tramos t JOIN zonas z ON z.id = t.zona_id),
  'todos los tramos son de Zona A');
SELECT pg_temp.afirmar(
  (SELECT bool_and(ST_IsValid(geocerca) AND NOT ST_IsEmpty(geocerca)
                   AND ST_Contains(geocerca, geom)) FROM tramos),
  'el trigger genera geocercas válidas que contienen el eje');
SELECT pg_temp.afirmar(
  (SELECT maximo_minutos / bloque_minutos * tarifa_bloque_centavos FROM zonas WHERE codigo = 'A') = 100
  AND (SELECT maximo_minutos / bloque_minutos * tarifa_bloque_centavos FROM zonas WHERE codigo = 'B') = 75,
  'costo máximo por sesión: A = 100 ¢, B = 75 ¢');

-- Geocerca de 15 m (RF-02) ------------------------------------------------------
-- Punto a ~8 m del eje del tramo 06 (0.000072° de longitud ≈ 8 m en Loja) → dentro.
SELECT pg_temp.afirmar(EXISTS (
  SELECT 1 FROM tramos t,
    LATERAL (SELECT ST_Translate(ST_LineInterpolatePoint(t.geom, 0.5), 0.000072, 0) AS p) x
  WHERE t.nombre LIKE 'Tramo 06%'
    AND ST_DWithin(t.geom::geography, x.p::geography, 15)), 'punto a 8 m del eje: dentro');
-- Punto a ~42 m → fuera de todos los tramos (FUERA_DE_GEOCERCA).
SELECT pg_temp.afirmar(NOT EXISTS (
  SELECT 1 FROM tramos t6,
    LATERAL (SELECT ST_Translate(ST_LineInterpolatePoint(t6.geom, 0.5), 0.000378, 0) AS p) x,
    tramos t
  WHERE t6.nombre LIKE 'Tramo 06%'
    AND ST_DWithin(t.geom::geography, x.p::geography, 15)), 'punto a 42 m del eje: fuera');

-- Datos de prueba -----------------------------------------------------------------
INSERT INTO usuarios (id, identificacion, nombres, apellidos, email, contrasena_hash, rol) VALUES
  ('00000000-0000-0000-0000-000000000001', '1100000001', 'Ana', 'Conductora', 'ana@ejemplo.ec', 'x', 'CONDUCTOR'),
  ('00000000-0000-0000-0000-000000000002', '1100000002', 'Luis', 'Controlador', 'luis@ejemplo.ec', 'x', 'CONTROLADOR');
INSERT INTO vehiculos (id, usuario_id, placa, marca, modelo) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000001', 'LBA1234', 'Kia', 'Rio'),
  ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-000000000001', 'LBB5678', 'Chevrolet', 'Aveo');
INSERT INTO billeteras (id, usuario_id, saldo_centavos) VALUES
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-000000000001', 500);

-- Usuarios y vehículos --------------------------------------------------------------
SELECT pg_temp.debe_fallar($$INSERT INTO usuarios (identificacion, nombres, apellidos, email, contrasena_hash, rol)
  VALUES ('1100000003', 'X', 'Y', 'ANA@EJEMPLO.EC', 'x', 'CONDUCTOR')$$, '23505', 'email único sin distinguir mayúsculas (citext)');
SELECT pg_temp.debe_fallar($$INSERT INTO vehiculos (usuario_id, placa, marca, modelo)
  VALUES ('00000000-0000-0000-0000-000000000001', 'lbc1111', 'X', 'Y')$$, '23514', 'placa en mayúsculas');

-- NFC (RF-01) -------------------------------------------------------------------------
INSERT INTO nfc_tags (vehiculo_id, uid, codigo_impreso)
  VALUES ('00000000-0000-0000-0000-0000000000a1', '04A1B2C3D4E5F6', 'LJ-AB12-CD34');
SELECT pg_temp.debe_fallar($$INSERT INTO nfc_tags (vehiculo_id, uid, codigo_impreso)
  VALUES ('00000000-0000-0000-0000-0000000000a1', '04FFFFFFFFFFFF', 'LJ-ZZ99-ZZ99')$$, '23505', 'un solo sticker activo por vehículo');
SELECT pg_temp.debe_fallar($$INSERT INTO nfc_tags (vehiculo_id, uid, codigo_impreso)
  VALUES ('00000000-0000-0000-0000-0000000000a2', '04A1B2C3D4E5F6', 'LJ-ZZ99-ZZ99')$$, '23505', 'UID activo no reasignable a otro vehículo');
SELECT pg_temp.debe_fallar($$INSERT INTO nfc_tags (vehiculo_id, uid, codigo_impreso)
  VALUES ('00000000-0000-0000-0000-0000000000a2', '04EEEEEEEEEEEE', 'LJ-AB12-CD34')$$, '23505', 'código impreso activo único');
SELECT pg_temp.debe_fallar($$INSERT INTO nfc_tags (vehiculo_id, uid, codigo_impreso)
  VALUES ('00000000-0000-0000-0000-0000000000a2', '04EEEEEEEEEEEE', 'LJ-1234')$$, '23514', 'formato LJ-XXXX-XXXX');
SELECT pg_temp.debe_fallar($$UPDATE nfc_tags SET estado = 'REVOCADO'
  WHERE uid = '04A1B2C3D4E5F6'$$, '23514', 'revocar exige revocado_en');
UPDATE nfc_tags SET estado = 'REVOCADO', revocado_en = now(),
       revocado_por = '00000000-0000-0000-0000-000000000002', motivo_revocacion = 'prueba'
 WHERE uid = '04A1B2C3D4E5F6';
INSERT INTO nfc_tags (vehiculo_id, uid, codigo_impreso)
  VALUES ('00000000-0000-0000-0000-0000000000a2', '04A1B2C3D4E5F6', 'LJ-AB12-CD34');
SELECT pg_temp.afirmar(true, 'tras revocación administrativa el UID puede vincularse de nuevo');

-- Billetera y recargas (RF-03, RNF-02) ----------------------------------------------
SELECT pg_temp.debe_fallar($$UPDATE billeteras SET saldo_centavos = -1$$, '23514', 'saldo nunca negativo');
INSERT INTO ordenes_recarga (id, usuario_id, codigo, monto_centavos) VALUES
  ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-000000000001', 'SIM-7K2Q', 1000);
SELECT pg_temp.debe_fallar($$INSERT INTO ordenes_recarga (usuario_id, codigo, monto_centavos)
  VALUES ('00000000-0000-0000-0000-000000000001', 'SIM-9X9X', 500)$$, '23505', 'una sola orden PENDIENTE por usuario');
SELECT pg_temp.debe_fallar($$INSERT INTO ordenes_recarga (usuario_id, codigo, monto_centavos)
  VALUES ('00000000-0000-0000-0000-000000000002', 'SIM-1A1A', 99)$$, '23514', 'recarga mínima $1.00');
INSERT INTO comprobantes_bancarios (numero_comprobante, mensaje_id, banco, remitente, monto_centavos,
  referencia, orden_id, recibido_en, estado)
  VALUES ('BL-000123', '<m1@bancodeloja.fin.ec>', 'BANCO_DE_LOJA', 'notificaciones@bancodeloja.fin.ec',
          1000, 'SIM-7K2Q', '00000000-0000-0000-0000-0000000000c1', now(), 'APLICADO');
SELECT pg_temp.debe_fallar($$INSERT INTO comprobantes_bancarios (numero_comprobante, mensaje_id, banco,
  remitente, monto_centavos, recibido_en) VALUES ('BL-000123', '<m2@x>', 'BANCO_DE_LOJA', 'r', 1000, now())$$,
  '23505', 'número de comprobante único (0 % doble acreditación)');
SELECT pg_temp.debe_fallar($$INSERT INTO comprobantes_bancarios (numero_comprobante, mensaje_id, banco,
  remitente, monto_centavos, recibido_en) VALUES ('BL-999', '<m1@bancodeloja.fin.ec>', 'PICHINCHA', 'r', 1000, now())$$,
  '23505', 'el mismo correo no se reprocesa');
INSERT INTO movimientos_billetera (billetera_id, tipo, concepto, monto_centavos, saldo_resultante_centavos, referencia, orden_id)
  VALUES ('00000000-0000-0000-0000-0000000000b1', 'CREDITO', 'RECARGA', 1000, 1500, 'SIM-7K2Q', '00000000-0000-0000-0000-0000000000c1');
SELECT pg_temp.debe_fallar($$UPDATE movimientos_billetera SET monto_centavos = 1$$, '23001', 'movimientos append-only (UPDATE)');
SELECT pg_temp.debe_fallar($$DELETE FROM movimientos_billetera$$, '23001', 'movimientos append-only (DELETE)');

-- Sesiones (RF-02, RF-05) ------------------------------------------------------------
INSERT INTO sesiones_parqueo (id, vehiculo_id, tramo_id, inicio_en, vence_en, tarifa_bloque_centavos,
  bloque_minutos, maximo_minutos, monto_reservado_centavos, latitud, longitud, idempotency_key)
SELECT '00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000a1', t.id,
       now() - interval '150 minutes', now() - interval '30 minutes', 25, 30, 120, 100,
       -3.999, -79.2038, '00000000-0000-0000-0000-0000000000e1'
FROM tramos t WHERE t.nombre LIKE 'Tramo 06%';
SELECT pg_temp.debe_fallar($$INSERT INTO sesiones_parqueo (vehiculo_id, tramo_id, vence_en, tarifa_bloque_centavos,
  bloque_minutos, maximo_minutos, monto_reservado_centavos, latitud, longitud, idempotency_key)
  SELECT '00000000-0000-0000-0000-0000000000a1', id, now() + interval '2 hours', 25, 30, 120, 100,
         -3.999, -79.2038, gen_random_uuid() FROM tramos LIMIT 1$$, '23505', 'una sola sesión ACTIVA por vehículo');
SELECT pg_temp.debe_fallar($$INSERT INTO sesiones_parqueo (vehiculo_id, tramo_id, vence_en, tarifa_bloque_centavos,
  bloque_minutos, maximo_minutos, monto_reservado_centavos, latitud, longitud, idempotency_key)
  SELECT '00000000-0000-0000-0000-0000000000a2', id, now() + interval '2 hours', 25, 30, 120, 100,
         -3.999, -79.2038, '00000000-0000-0000-0000-0000000000e1' FROM tramos LIMIT 1$$, '23505', 'Idempotency-Key única');
SELECT pg_temp.debe_fallar($$UPDATE sesiones_parqueo SET estado = 'FINALIZADA', fin_en = now()
  WHERE id = '00000000-0000-0000-0000-0000000000d1'$$, '23514', 'una sesión cerrada exige liquidación');
SELECT pg_temp.debe_fallar($$UPDATE sesiones_parqueo SET estado = 'FINALIZADA', fin_en = now(),
  monto_cobrado_centavos = 50, reembolso_centavos = 10 WHERE id = '00000000-0000-0000-0000-0000000000d1'$$,
  '23514', 'cobrado + reembolso = reservado');

-- Estado fiscal (RF-04): vencida hace 30 min > 15 min de gracia → VENCIDO.
SELECT pg_temp.afirmar(estado_fiscal(s) = 'VENCIDO', 'estado fiscal VENCIDO tras la gracia')
  FROM sesiones_parqueo s WHERE id = '00000000-0000-0000-0000-0000000000d1';
SELECT pg_temp.afirmar(estado_fiscal(s, s.vence_en + interval '10 minutes') = 'EN_GRACIA', 'estado fiscal EN_GRACIA')
  FROM sesiones_parqueo s WHERE id = '00000000-0000-0000-0000-0000000000d1';
SELECT pg_temp.afirmar(estado_fiscal(s, s.inicio_en + interval '1 minute') = 'ACTIVO', 'estado fiscal ACTIVO')
  FROM sesiones_parqueo s WHERE id = '00000000-0000-0000-0000-0000000000d1';

-- Liquidación: 1 min → 1 bloque (25 ¢); 31 min → 2 bloques (50 ¢); 5 h → tope 4 bloques (100 ¢).
SELECT pg_temp.afirmar(
  (SELECT (l.monto_cobrado_centavos, l.reembolso_centavos) = (25, 75) FROM liquidar_sesion(s, s.inicio_en + interval '1 minute') l)
  AND (SELECT l.monto_cobrado_centavos = 50 FROM liquidar_sesion(s, s.inicio_en + interval '31 minutes') l)
  AND (SELECT l.monto_cobrado_centavos = 100 FROM liquidar_sesion(s, s.inicio_en + interval '5 hours') l),
  'liquidación por bloques con mínimo y tope')
  FROM sesiones_parqueo s WHERE id = '00000000-0000-0000-0000-0000000000d1';

UPDATE sesiones_parqueo s SET estado = 'FINALIZADA', fin_en = now(),
       monto_cobrado_centavos = l.monto_cobrado_centavos, reembolso_centavos = l.reembolso_centavos
  FROM sesiones_parqueo s2, LATERAL liquidar_sesion(s2, now()) l
 WHERE s.id = s2.id AND s.id = '00000000-0000-0000-0000-0000000000d1';
SELECT pg_temp.afirmar(estado_fiscal(s) = 'SIN_SESION', 'sesión finalizada → SIN_SESION')
  FROM sesiones_parqueo s WHERE id = '00000000-0000-0000-0000-0000000000d1';

-- Infracciones (Ordenanza 050-2022) ----------------------------------------------------
SELECT pg_temp.afirmar(
  (SELECT (monto_centavos, cepo, grua) = (300, false, false) FROM sugerir_infraccion(16))
  AND (SELECT (monto_centavos, cepo, grua) = (500, true, false) FROM sugerir_infraccion(45))
  AND (SELECT (monto_centavos, cepo, grua) = (1000, true, false) FROM sugerir_infraccion(120))
  AND (SELECT (monto_centavos, cepo, grua) = (4000, true, true) FROM sugerir_infraccion(121))
  AND NOT EXISTS (SELECT 1 FROM sugerir_infraccion(15)),
  'tabla de sanciones 16–30 / 31–60 / 61–120 / >120 min');
SELECT pg_temp.debe_fallar($$INSERT INTO infracciones (sesion_id, vehiculo_id, controlador_id, minutos_excedidos, monto_centavos)
  VALUES ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000a1',
          '00000000-0000-0000-0000-000000000002', 15, 300)$$, '23514', 'no hay infracción dentro de la gracia');

-- Fiscalización ------------------------------------------------------------------------
INSERT INTO turnos_controlador (controlador_id, zona_id, inicio_en, fin_en)
  SELECT '00000000-0000-0000-0000-000000000002', id, '2026-12-10 13:00Z', '2026-12-10 21:00Z' FROM zonas WHERE codigo = 'A';
SELECT pg_temp.debe_fallar($$INSERT INTO turnos_controlador (controlador_id, zona_id, inicio_en, fin_en)
  SELECT '00000000-0000-0000-0000-000000000002', id, '2026-12-10 20:00Z', '2026-12-11 02:00Z' FROM zonas WHERE codigo = 'B'$$,
  '23P01', 'turnos de un controlador no se cruzan');
SELECT pg_temp.debe_fallar($$INSERT INTO turnos_controlador (controlador_id, zona_id, inicio_en, fin_en)
  SELECT '00000000-0000-0000-0000-000000000001', id, '2026-12-10 13:00Z', '2026-12-10 21:00Z' FROM zonas WHERE codigo = 'A'$$,
  '23514', 'solo un CONTROLADOR puede tener turnos');
INSERT INTO verificaciones (controlador_id, vehiculo_id, metodo, estado_fiscal)
  VALUES ('00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a2', 'PLACA', 'SIN_SESION');
SELECT pg_temp.debe_fallar($$DELETE FROM verificaciones$$, '23001', 'verificaciones append-only');
INSERT INTO auditoria (actor_id, accion, entidad, entidad_id)
  VALUES ('00000000-0000-0000-0000-000000000002', 'NFC_REVOCADO', 'nfc_tags', 'prueba');
SELECT pg_temp.debe_fallar($$DELETE FROM auditoria$$, '23001', 'auditoría append-only');

\echo 'Esquema TS-03 verificado: todas las reglas se cumplen.'
ROLLBACK;
