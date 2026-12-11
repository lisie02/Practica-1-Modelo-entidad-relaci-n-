#!/usr/bin/env bash
# Parte 3: ejecuta en orden cada consulta de consultas/ y muestra su pregunta y su resultado.
set -euo pipefail
cd "$(dirname "$0")/.."
for f in consultas/*.sql; do
  echo
  echo "================================================================"
  echo "$(basename "$f")"
  grep -E '^-- (Tema|Pregunta):' "$f" | sed 's/^-- //'
  echo "----------------------------------------------------------------"
  psql -X -q -v ON_ERROR_STOP=1 -d ecodata -P pager=off -f "$f"
done
