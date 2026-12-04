#!/bin/sh
# Aplica todas las migraciones en orden. Cada archivo es idempotente, así que
# se puede ejecutar en cada arranque (`docker compose up`) sin romper nada.
# Uso: DATABASE_URL=postgresql://usuario:clave@host:5432/base ./database/migrar.sh
set -eu
export PGOPTIONS="${PGOPTIONS:-} -c client_min_messages=warning"
DIR="$(dirname "$0")/migrations"
for archivo in "$DIR"/*.sql; do
  echo "Aplicando $(basename "$archivo")"
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -f "$archivo"
done
