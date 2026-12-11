-- Tema: Subconsultas correlacionadas
-- Pregunta: ¿Qué productos del catálogo no tienen ninguna medición de impacto? (NOT EXISTS)
SELECT p.nombre
FROM producto p
WHERE NOT EXISTS (SELECT 1
                  FROM impacto_ambiental i
                  WHERE i.id_producto = p.id_producto)
ORDER BY p.nombre;
