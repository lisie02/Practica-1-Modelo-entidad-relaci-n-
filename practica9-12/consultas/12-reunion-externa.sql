-- Tema: Reunión
-- Pregunta: ¿Cuál es el CO2 de cada producto del catálogo, incluyendo los que aún no tienen medición? (reunión externa)
SELECT p.nombre AS producto,
       COALESCE(i.emisiones_co2::text, 'sin medición') AS emisiones_co2
FROM producto p
LEFT JOIN impacto_ambiental i ON i.id_producto = p.id_producto
ORDER BY i.emisiones_co2 NULLS LAST, p.nombre;
