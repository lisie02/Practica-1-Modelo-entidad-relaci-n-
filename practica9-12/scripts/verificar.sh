#!/usr/bin/env bash
# Parte 5: verifica que algunas consultas devuelvan EXACTAMENTE lo esperado.
# Termina con error (codigo 1) si alguna no coincide. Lo usan el contenedor y GitHub Actions.
set -euo pipefail
cd "$(dirname "$0")/.."
fallas=0

esperar() {   # esperar "descripcion" "valor esperado" "consulta SQL"
  local obtenido
  obtenido=$(psql -X -q -v ON_ERROR_STOP=1 -d ecodata -tA -c "$3")
  if [[ "$obtenido" == "$2" ]]; then
    echo "OK    $1 -> $obtenido"
  else
    echo "FALLA $1: se esperaba [$2] y se obtuvo [$obtenido]"
    fallas=$((fallas + 1))
  fi
}

esperar "Productos en el catalogo" "10" \
  "SELECT COUNT(*) FROM producto"
esperar "Consulta 11 (reunion interna): productos con medicion" "3" \
  "SELECT COUNT(*) FROM producto p JOIN impacto_ambiental i ON i.id_producto = p.id_producto"
esperar "Consulta 12 (reunion externa): conserva todo el catalogo" "10" \
  "SELECT COUNT(*) FROM producto p LEFT JOIN impacto_ambiental i ON i.id_producto = p.id_producto"
esperar "Consulta 24 (todos): categorias solo con materiales reciclables" "Envases para bebidas" \
  "$(grep -v '^--' consultas/24-correlacionada-todos.sql | tr '\n' ' ' | sed 's/;\s*$//')"
esperar "Calculo C4 (division): fuentes que reportan todos los envases" \
  "UANL - Sustentabilidad de materiales para envasado de refrescos" \
  "$(grep -v '^--' calculo/c4-fuentes-todos-envases.sql | tr '\n' ' ' | sed 's/;\s*$//')"
esperar "Bitacora: 120 000 renglones sinteticos" "120000" \
  "SELECT COUNT(*) FROM bitacora_consulta"
esperar "Disparador 4.2: consultas_totales cuadra con la bitacora" "0" \
  "SELECT COUNT(*) FROM producto p WHERE p.consultas_totales <> (SELECT COUNT(*) FROM bitacora_consulta b WHERE b.id_producto = p.id_producto)"

if (( fallas > 0 )); then
  echo "== $fallas verificacion(es) fallaron"
  exit 1
fi
echo "== Todas las verificaciones pasaron"
