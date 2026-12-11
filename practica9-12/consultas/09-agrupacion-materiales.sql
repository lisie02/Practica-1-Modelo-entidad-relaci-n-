-- Tema: Agrupación
-- Pregunta: ¿Qué materiales se usan en más de un producto?
SELECT m.nombre AS material, COUNT(*) AS productos
FROM producto_material pm
JOIN material m ON m.id_material = pm.id_material
GROUP BY m.nombre
HAVING COUNT(*) > 1
ORDER BY productos DESC, material;
