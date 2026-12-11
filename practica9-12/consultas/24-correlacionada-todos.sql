-- Tema: Subconsultas correlacionadas
-- Pregunta: ¿En qué categorías TODOS los productos están hechos solo de materiales reciclables? (NOT EXISTS doble)
SELECT c.nombre AS categoria
FROM categoria c
WHERE EXISTS (SELECT 1 FROM producto p WHERE p.id_categoria = c.id_categoria)
  AND NOT EXISTS (
        SELECT 1
        FROM producto p
        WHERE p.id_categoria = c.id_categoria
          AND EXISTS (SELECT 1
                      FROM producto_material pm
                      JOIN material m ON m.id_material = pm.id_material
                      WHERE pm.id_producto = p.id_producto
                        AND m.reciclable IS NOT TRUE))
ORDER BY c.nombre;
