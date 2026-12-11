-- Tema: Reunión
-- Pregunta: ¿Qué pares de productos comparten al menos un material? (reunión de una tabla consigo misma)
SELECT p1.nombre AS producto_1, p2.nombre AS producto_2, m.nombre AS material_compartido
FROM producto_material a
JOIN producto_material b ON b.id_material = a.id_material
                        AND a.id_producto < b.id_producto
JOIN producto p1 ON p1.id_producto = a.id_producto
JOIN producto p2 ON p2.id_producto = b.id_producto
JOIN material m  ON m.id_material  = a.id_material
ORDER BY material_compartido, producto_1;
