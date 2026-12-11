-- Tema: Subconsultas en WHERE
-- Pregunta: ¿Qué productos contienen algún material no reciclable o de reciclabilidad desconocida? (IN con varias filas)
SELECT nombre
FROM producto
WHERE id_producto IN (SELECT pm.id_producto
                      FROM producto_material pm
                      JOIN material m ON m.id_material = pm.id_material
                      WHERE m.reciclable IS NOT TRUE)
ORDER BY nombre;
