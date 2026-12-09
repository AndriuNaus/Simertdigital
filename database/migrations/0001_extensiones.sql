-- TS-03 · 0001 — Extensiones (docs/MODELO_DATOS.md §7)
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;    -- gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS citext;      -- usuarios.email sin distinguir mayúsculas
CREATE EXTENSION IF NOT EXISTS btree_gist;  -- exclusión de turnos cruzados
