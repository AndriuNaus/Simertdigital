#!/usr/bin/env bash
# Aplica database/migrations/*.sql en orden, cada una en su propia transacción.
# - Dentro del contenedor `db` se ejecuta sola la primera vez que se crea el
#   volumen (montada en /docker-entrypoint-initdb.d por docker-compose.yml).
# - A mano: DATABASE_URL=postgresql://simert:clave@localhost:5432/simert ./database/aplicar_migraciones.sh
set -euo pipefail

DIR_MIGRACIONES="${DIR_MIGRACIONES:-$(cd "$(dirname "$0")" && pwd)/migrations}"
if [[ ! -d "$DIR_MIGRACIONES" && -d /simert/migrations ]]; then
  DIR_MIGRACIONES=/simert/migrations
fi

if [[ -n "${DATABASE_URL:-}" ]]; then
  conexion=("${DATABASE_URL/postgresql+asyncpg/postgresql}")
else
  # Modo initdb del contenedor oficial: socket local con las variables POSTGRES_*.
  conexion=(--username "${POSTGRES_USER:-postgres}" --dbname "${POSTGRES_DB:-postgres}")
fi

for archivo in "$DIR_MIGRACIONES"/*.sql; do
  echo "→ $(basename "$archivo")"
  psql "${conexion[@]}" -v ON_ERROR_STOP=1 --single-transaction --quiet -f "$archivo"
done
echo "Migraciones aplicadas."
