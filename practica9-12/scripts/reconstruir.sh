#!/usr/bin/env bash
# Practica 9-12, ejercicio 2.1: borra y vuelve a crear la base ecodata,
# aplica las migraciones en orden y muestra el conteo de renglones por tabla.
# Se ejecuta desde la carpeta practica9-12. Lee la conexion de PGHOST,
# PGPORT, PGUSER y PGPASSWORD (nunca de este archivo).
set -euo pipefail

cd "$(dirname "$0")/.."
BASE=ecodata
export PGOPTIONS="-c client_min_messages=warning"
PSQL=(psql -X -v ON_ERROR_STOP=1 --quiet)

echo "== 1. DROP DATABASE / CREATE DATABASE $BASE"
"${PSQL[@]}" -d postgres -c "DROP DATABASE IF EXISTS $BASE WITH (FORCE);"
"${PSQL[@]}" -d postgres -c "CREATE DATABASE $BASE;"

echo "== 2. Migraciones en orden"
for f in migraciones/*.sql; do
  echo "   -> $f"
  "${PSQL[@]}" -d "$BASE" -f "$f" > /dev/null
done

echo "== 3. Conteo de renglones por tabla"
"${PSQL[@]}" -d "$BASE" <<'SQL'
SELECT table_name AS tabla,
       (xpath('/row/n/text()',
              query_to_xml(format('SELECT count(*) AS n FROM public.%I', table_name),
                           false, true, '')))[1]::text::int AS renglones
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY table_name;
SQL
echo "== Base $BASE reconstruida sin errores."
