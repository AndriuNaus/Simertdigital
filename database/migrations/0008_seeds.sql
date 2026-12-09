-- TS-03 · 0008 — Datos semilla: zonas y los 11 tramos de la calle 18 de Noviembre
-- Tarifas: Ordenanza 050-2022 (MODELO_DATOS §6). Bloque mínimo = 25 ¢.
INSERT INTO zonas (codigo, nombre, tarifa_hora_centavos, tarifa_bloque_centavos,
                   bloque_minutos, maximo_minutos, gracia_minutos) VALUES
  ('A', 'Centro Histórico', 50, 25, 30, 120, 15),
  ('B', 'Perímetro regulado', 25, 25, 60, 180, 15);

-- Ejes: OpenStreetMap (© colaboradores de OpenStreetMap, ODbL), igual que
-- database/seeds/tramos.geojson. capacidad_cajones es una ESTIMACIÓN por
-- longitud (una acera, 70 % útil, 6 m por cajón): reemplazar con el conteo
-- del dataset KDD (TS-01) y ajustar en las pruebas de campo (TS-15).
-- La geocerca de 15 m la genera el trigger tramos_geocerca.
INSERT INTO tramos (zona_id, nombre, desde_calle, hasta_calle, capacidad_cajones, longitud_m, geom)
SELECT z.id, v.nombre, v.desde, v.hasta, v.cap, v.longitud, ST_GeomFromText(v.wkt, 4326)
FROM zonas z
CROSS JOIN (VALUES
  ('Tramo 01 — 18 de Noviembre (Imbabura a Cristobal Colón)', 'Imbabura', 'Cristobal Colón', 12, 110.91, 'LINESTRING(-79.2042771 -3.9943933, -79.2041739 -3.9953854)'),
  ('Tramo 02 — 18 de Noviembre (Cristobal Colón a José Antonio Eguigüren)', 'Cristobal Colón', 'José Antonio Eguigüren', 13, 114.05, 'LINESTRING(-79.2041739 -3.9953854, -79.2040969 -3.9964082)'),
  ('Tramo 03 — 18 de Noviembre (José Antonio Eguigüren a 10 de Agosto)', 'José Antonio Eguigüren', '10 de Agosto', 11, 101.02, 'LINESTRING(-79.2040969 -3.9964082, -79.2040397 -3.9973149)'),
  ('Tramo 04 — 18 de Noviembre (10 de Agosto a Vicente Rocafuerte)', '10 de Agosto', 'Vicente Rocafuerte', 13, 113.72, 'LINESTRING(-79.2040397 -3.9973149, -79.2039598 -3.9983345)'),
  ('Tramo 05 — 18 de Noviembre (Vicente Rocafuerte a Miguel Riofrío)', 'Vicente Rocafuerte', 'Miguel Riofrío', 13, 119.66, 'LINESTRING(-79.2039598 -3.9983345, -79.203872 -3.9994071)'),
  ('Tramo 06 — 18 de Noviembre (Miguel Riofrío a Azuay)', 'Miguel Riofrío', 'Azuay', 12, 110.61, 'LINESTRING(-79.203872 -3.9994071, -79.2037808 -4.0003977)'),
  ('Tramo 07 — 18 de Noviembre (Azuay a Alonso de Mercadillo)', 'Azuay', 'Alonso de Mercadillo', 13, 115.97, 'LINESTRING(-79.2037808 -4.0003977, -79.2037053 -4.0014379)'),
  ('Tramo 08 — 18 de Noviembre (Alonso de Mercadillo a Lourdes)', 'Alonso de Mercadillo', 'Lourdes', 14, 121.38, 'LINESTRING(-79.2037053 -4.0014379, -79.2036443 -4.0025278)'),
  ('Tramo 09 — 18 de Noviembre (Lourdes a Catacocha)', 'Lourdes', 'Catacocha', 15, 136.92, 'LINESTRING(-79.2036443 -4.0025278, -79.2035225 -4.0037531)'),
  ('Tramo 10 — 18 de Noviembre (Catacocha a Cariamanga)', 'Catacocha', 'Cariamanga', 11, 101.06, 'LINESTRING(-79.2035225 -4.0037531, -79.2035173 -4.0038169, -79.2034842 -4.0043724, -79.2034671 -4.0046603)'),
  ('Tramo 11 — 18 de Noviembre (Cariamanga a Celica)', 'Cariamanga', 'Celica', 16, 145.55, 'LINESTRING(-79.2034671 -4.0046603, -79.2034213 -4.0052499, -79.2034083 -4.0054165, -79.2033865 -4.0056534, -79.2033521 -4.0059641)')
) AS v(nombre, desde, hasta, cap, longitud, wkt)
WHERE z.codigo = 'A';
