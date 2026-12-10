-- C3 (∃ anidado). ¿Qué fuentes reportan el impacto de algún producto hecho de vidrio?
SELECT f.nombre
FROM fuente f
WHERE EXISTS (SELECT 1
              FROM impacto_ambiental i
              WHERE i.id_fuente = f.id_fuente
                AND EXISTS (SELECT 1
                            FROM producto_material pm
                            JOIN material m ON m.id_material = pm.id_material
                            WHERE pm.id_producto = i.id_producto
                              AND m.nombre = 'Vidrio'))
ORDER BY f.nombre;
