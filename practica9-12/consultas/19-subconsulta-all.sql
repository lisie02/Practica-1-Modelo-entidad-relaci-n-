-- Tema: Subconsultas en WHERE
-- Pregunta: ¿Qué producto medido consume más energía que todos los demás? (>= ALL)
SELECT p.nombre, i.consumo_energia
FROM producto p
JOIN impacto_ambiental i ON i.id_producto = p.id_producto
WHERE i.consumo_energia >= ALL (SELECT consumo_energia
                                FROM impacto_ambiental
                                WHERE consumo_energia IS NOT NULL);
