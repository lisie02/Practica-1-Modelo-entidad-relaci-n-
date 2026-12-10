#!/usr/bin/env bash
# Punto de entrada del contenedor "runner" (Parte 5).
# Por ahora reconstruye la base; en los siguientes pasos se agregan
# las consultas de la Parte 3 y las pruebas de la Parte 4.
set -euo pipefail
cd "$(dirname "$0")"
bash reconstruir.sh
