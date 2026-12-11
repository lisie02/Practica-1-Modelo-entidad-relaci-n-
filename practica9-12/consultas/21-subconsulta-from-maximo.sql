-- Tema: Subconsultas en FROM
-- Pregunta: En cada categoría, ¿qué producto(s) usan más materiales? (con empates)
SELECT t.categoria, t.producto, t.materiales
FROM (SELECT c.nombre AS categoria, p.nombre AS producto, COUNT(*) AS materiales
      FROM producto p
      JOIN categoria c          ON c.id_categoria = p.id_categoria
      JOIN producto_material pm ON pm.id_producto = p.id_producto
      GROUP BY c.nombre, p.nombre) AS t
JOIN (SELECT categoria, MAX(materiales) AS maximo
      FROM (SELECT c.nombre AS categoria, p.id_producto, COUNT(*) AS materiales
            FROM producto p
            JOIN categoria c          ON c.id_categoria = p.id_categoria
            JOIN producto_material pm ON pm.id_producto = p.id_producto
            GROUP BY c.nombre, p.id_producto) AS x
      GROUP BY categoria) AS mx
  ON mx.categoria = t.categoria AND t.materiales = mx.maximo
ORDER BY t.categoria, t.producto;
