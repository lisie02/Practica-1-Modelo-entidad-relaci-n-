-- Tema: Proyección, duplicados y orden
-- Pregunta: ¿Cuál es el catálogo de productos ordenado por categoría y, dentro de cada una, por nombre?
SELECT c.nombre AS categoria, p.nombre AS producto, p.marca
FROM producto p
JOIN categoria c ON c.id_categoria = p.id_categoria
ORDER BY c.nombre ASC, p.nombre ASC;
