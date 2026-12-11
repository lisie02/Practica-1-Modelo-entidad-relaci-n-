-- Q3. Etiqueta "producto (material)" para el reporte. Concatenacion con || (estandar SQL).
SELECT p.nombre || ' (' || m.nombre || ')' AS etiqueta
FROM producto p
JOIN producto_material pm ON pm.id_producto = p.id_producto
JOIN material m ON m.id_material = pm.id_material
ORDER BY p.id_producto;
