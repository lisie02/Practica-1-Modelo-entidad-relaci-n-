-- Tema: Condiciones
-- Pregunta: ¿Qué productos tienen «acero» en su nombre?
SELECT nombre
FROM producto
WHERE nombre LIKE '%acero%'
ORDER BY nombre;
