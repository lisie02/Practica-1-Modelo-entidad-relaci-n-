-- Tema: Subconsultas en FROM
-- Pregunta: ¿Cuántos materiales tiene en promedio un producto de cada categoría? (promedio de un conteo)
SELECT categoria,
       COUNT(*)                     AS productos,
       ROUND(AVG(materiales), 2)    AS materiales_promedio,
       MAX(materiales)              AS materiales_maximo
FROM (SELECT c.nombre AS categoria, p.id_producto, COUNT(pm.id_material) AS materiales
      FROM producto p
      JOIN categoria c ON c.id_categoria = p.id_categoria
      LEFT JOIN producto_material pm ON pm.id_producto = p.id_producto
      GROUP BY c.nombre, p.id_producto) AS por_producto
GROUP BY categoria
ORDER BY categoria;
