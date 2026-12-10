-- C5 (¬∃ → NOT EXISTS). ¿Qué materiales del catálogo no se usan en ningún producto?
SELECT m.nombre
FROM material m
WHERE NOT EXISTS (SELECT 1
                  FROM producto_material pm
                  WHERE pm.id_material = m.id_material)
ORDER BY m.nombre;
