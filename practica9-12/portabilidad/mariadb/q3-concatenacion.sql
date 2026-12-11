-- Q3 a) La MISMA sentencia que en PostgreSQL. En MariaDB/MySQL, con el sql_mode por
-- omision, || es el operador logico OR: no marca error, devuelve 0 en cada fila.
SELECT p.nombre || ' (' || m.nombre || ')' AS etiqueta
FROM producto p
JOIN producto_material pm ON pm.id_producto = p.id_producto
JOIN material m ON m.id_material = pm.id_material
ORDER BY p.id_producto;

-- Q3 b) Version corregida con CONCAT (funcion que existe en ambos gestores).
SELECT CONCAT(p.nombre, ' (', m.nombre, ')') AS etiqueta
FROM producto p
JOIN producto_material pm ON pm.id_producto = p.id_producto
JOIN material m ON m.id_material = pm.id_material
ORDER BY p.id_producto;
