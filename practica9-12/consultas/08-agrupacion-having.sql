-- Tema: Agrupación
-- Pregunta: ¿Qué categorías tienen más de 3 productos?
SELECT c.nombre AS categoria, COUNT(*) AS productos
FROM producto p
JOIN categoria c ON c.id_categoria = p.id_categoria
GROUP BY c.nombre
HAVING COUNT(*) > 3
ORDER BY productos DESC;
