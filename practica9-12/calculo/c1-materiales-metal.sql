-- C1. ¿Qué materiales del catálogo son de tipo metal?
SELECT m.nombre
FROM material m
WHERE m.tipo = 'Metal'
ORDER BY m.nombre;
