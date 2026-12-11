-- Tema: Proyección, duplicados y orden
-- Pregunta: ¿Qué combinaciones distintas de categoría y tipo de material existen en el catálogo?
SELECT DISTINCT c.nombre AS categoria, m.tipo AS tipo_material
FROM producto p
JOIN categoria c          ON c.id_categoria = p.id_categoria
JOIN producto_material pm ON pm.id_producto = p.id_producto
JOIN material m           ON m.id_material  = pm.id_material
ORDER BY categoria, tipo_material;
