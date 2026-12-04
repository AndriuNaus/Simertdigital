-- TS-03 · docs/MODELO_DATOS.md §6: zonas de la Ordenanza 050-2022 y tramos de
-- la calle 18 de Noviembre. Idempotente: no duplica filas si se vuelve a correr.
--
-- PROVISIONAL: la geometría y los cajones de los 11 tramos son valores de
-- desarrollo (eje recto de ~100 m por cuadra y 10 cajones). Deben reemplazarse
-- por el trazado real y la capacidad del dataset KDD; la fuente editable es
-- database/seeds/tramos.geojson.
INSERT INTO zonas (codigo, nombre, tarifa_hora_centavos, tarifa_bloque_centavos,
                   bloque_minutos, maximo_minutos, gracia_minutos)
VALUES
  ('A', 'Centro Histórico', 50, 25, 30, 120, 15),
  ('B', 'Perímetro regulado', 25, 25, 60, 180, 15)
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO tramos (zona_id, nombre, capacidad_cajones, longitud_m, geom)
SELECT z.id, t.nombre, t.capacidad,
       round(ST_Length(ST_GeomFromText(t.wkt, 4326)::geography)::numeric, 2),
       ST_GeomFromText(t.wkt, 4326)
FROM (VALUES
  ('Tramo 01 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -3.9939, -79.204318 -3.9948)'),
  ('Tramo 02 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -3.9948, -79.204318 -3.9957)'),
  ('Tramo 03 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -3.9957, -79.204318 -3.9966)'),
  ('Tramo 04 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -3.9966, -79.204318 -3.9975)'),
  ('Tramo 05 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -3.9975, -79.204318 -3.9984)'),
  ('Tramo 06 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -3.9984, -79.204318 -3.9993)'),
  ('Tramo 07 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -3.9993, -79.204318 -4.0002)'),
  ('Tramo 08 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -4.0002, -79.204318 -4.0011)'),
  ('Tramo 09 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -4.0011, -79.204318 -4.002)'),
  ('Tramo 10 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -4.002, -79.204318 -4.0029)'),
  ('Tramo 11 — 18 de Noviembre', 10, 'LINESTRING(-79.204318 -4.0029, -79.204318 -4.0038)')
) AS t(nombre, capacidad, wkt)
JOIN zonas z ON z.codigo = 'A'
WHERE NOT EXISTS (SELECT 1 FROM tramos x WHERE x.nombre = t.nombre);
