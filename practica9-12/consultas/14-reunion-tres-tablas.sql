-- Tema: Reunión
-- Pregunta: ¿Qué productos desechables contienen un material que no es reciclable o cuya reciclabilidad se desconoce? (cuatro tablas)
SELECT p.nombre AS producto, m.nombre AS material, m.reciclable
FROM producto p
JOIN categoria c          ON c.id_categoria = p.id_categoria
JOIN producto_material pm ON pm.id_producto = p.id_producto
JOIN material m           ON m.id_material  = pm.id_material
WHERE c.nombre = 'Productos desechables'
  AND m.reciclable IS NOT TRUE
ORDER BY p.nombre;
