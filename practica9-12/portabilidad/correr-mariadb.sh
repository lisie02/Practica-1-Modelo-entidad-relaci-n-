#!/usr/bin/env bash
# Ejercicio 2.3: carga el esquema y los datos de EcoData en MariaDB y ejecuta las
# 5 consultas. Lo usa el servicio "mariadb-runner" del perfil "portabilidad".
set -euo pipefail
cd "$(dirname "$0")"
M=(mariadb -h "${MARIADB_HOST:-mariadb}" -u root --default-character-set=utf8mb4)
export MYSQL_PWD="${MARIADB_ROOT_PASSWORD:-solo_desarrollo_local}"

echo "== Version del gestor"
"${M[@]}" -e "SELECT VERSION() AS version;"
echo "== Esquema y datos"
"${M[@]}" < mariadb/01-esquema.sql
"${M[@]}" < mariadb/02-datos.sql
"${M[@]}" ecodata --table -e "SELECT 'impacto_ambiental' AS tabla, COUNT(*) AS renglones FROM impacto_ambiental
                               UNION ALL SELECT 'producto', COUNT(*) FROM producto
                               UNION ALL SELECT 'material', COUNT(*) FROM material;"
for f in mariadb/q*.sql; do
  echo "== $f"
  "${M[@]}" ecodata --table < "$f"
done
echo "== Portabilidad: 5 consultas ejecutadas en MariaDB."
