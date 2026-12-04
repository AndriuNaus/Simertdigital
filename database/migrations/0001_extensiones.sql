-- TS-03 · docs/MODELO_DATOS.md §7: extensiones requeridas por el esquema.
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;   -- gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS citext;     -- usuarios.email
CREATE EXTENSION IF NOT EXISTS btree_gist; -- exclusión de turnos cruzados
