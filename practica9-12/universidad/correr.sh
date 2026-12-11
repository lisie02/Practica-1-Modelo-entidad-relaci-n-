#!/usr/bin/env bash
# Ejercicios 3.2 y 4.1 sobre universidad_avanzada (perfil "universidad" de compose.yaml).
set -euo pipefail
cd "$(dirname "$0")"
M=(mariadb -h "${MARIADB_HOST:-mariadb}" -u root --default-character-set=utf8mb4)
export MYSQL_PWD="${MARIADB_ROOT_PASSWORD:-solo_desarrollo_local}"

DML=$(ls DML*.sql datos*.sql 2>/dev/null | head -1 || true)
if [[ -z "$DML" ]]; then echo "Falta el archivo de datos (DML*.sql) en practica9-12/universidad/"; exit 1; fi

echo "== Version: $("${M[@]}" -N -e 'SELECT VERSION()')"
echo "== Cargando DDL_MySQL.sql y $DML en universidad_avanzada"
"${M[@]}" < DDL_MySQL.sql
"${M[@]}" universidad_avanzada < "$DML"
"${M[@]}" universidad_avanzada --table -e "SELECT * FROM estadisticas_generales;"

echo
echo "################ 3.2 CUESTIONARIO 21-40 ################"
"${M[@]}" --table --comments -v < ../cuestionario-21-40.sql

echo
echo "################ 4.1 COPIA universidad_copia ################"
"${M[@]}" -e "DROP DATABASE IF EXISTS universidad_copia; CREATE DATABASE universidad_copia CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mariadb-dump -h "${MARIADB_HOST:-mariadb}" -u root --routines --triggers universidad_avanzada \
  | "${M[@]}" universidad_copia
"${M[@]}" --table < 4.1-inscritos-disparadores.sql
echo "== universidad: terminado"
