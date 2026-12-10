#!/usr/bin/env bash
# Ejercicio 2.3: las mismas 5 consultas en PostgreSQL, para comparar resultados.
set -euo pipefail
cd "$(dirname "$0")"
for f in postgresql/q*.sql; do
  echo "== $f"
  psql -X -d ecodata -f "$f"
done
