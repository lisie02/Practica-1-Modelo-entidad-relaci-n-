-- Tema: Consultas analíticas
-- Pregunta: ¿Qué fracción de los productos de cada tipo de material tiene ya una medición de impacto? (expresión WITH)
WITH producto_tipo AS (
    SELECT DISTINCT m.tipo, p.id_producto
    FROM producto p
    JOIN producto_material pm ON pm.id_producto = p.id_producto
    JOIN material m           ON m.id_material  = pm.id_material
),
medidos AS (
    SELECT DISTINCT id_producto FROM impacto_ambiental
)
SELECT pt.tipo,
       COUNT(*)                       AS productos,
       COUNT(md.id_producto)          AS con_medicion,
       ROUND(100.0 * COUNT(md.id_producto) / COUNT(*), 1) AS porcentaje_medido
FROM producto_tipo pt
LEFT JOIN medidos md ON md.id_producto = pt.id_producto
GROUP BY pt.tipo
ORDER BY porcentaje_medido DESC, pt.tipo;
