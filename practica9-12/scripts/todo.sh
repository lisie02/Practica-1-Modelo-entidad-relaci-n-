#!/usr/bin/env bash
# Punto de entrada del contenedor "runner" (Parte 5).
# 1) Reconstruye la base desde cero.  2) Ejecuta las consultas.  3) Ejecuta las pruebas.
# Cualquier error detiene todo y el contenedor termina con codigo distinto de 0.
set -euo pipefail
cd "$(dirname "$0")/.."
PSQL=(psql -X -v ON_ERROR_STOP=1 -d ecodata)

bash scripts/reconstruir.sh

echo
echo "################ CONSULTAS (PARTE 3) ################"
bash scripts/consultas.sh

echo
echo "################ VERIFICACION DE RESULTADOS ################"
bash scripts/verificar.sh

echo
echo "################ PRUEBAS ################"
for f in pruebas/*.sql; do
  echo
  echo "======== $f"
  "${PSQL[@]}" -f "$f"
done

echo
echo "################ EDICION EN LOTE (2.4) ################"
"${PSQL[@]}" -f edicion/2.4-archivar-solicitudes.sql

echo
echo "== TODO TERMINO SIN ERRORES"
