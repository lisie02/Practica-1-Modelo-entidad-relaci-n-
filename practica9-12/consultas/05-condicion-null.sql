-- Tema: Condiciones
-- Pregunta: ¿De qué materiales no se sabe si son reciclables? (comparar = NULL con IS NULL)
SELECT 'reciclable = NULL'  AS condicion, COUNT(*) AS materiales FROM material WHERE reciclable = NULL
UNION ALL
SELECT 'reciclable IS NULL', COUNT(*) FROM material WHERE reciclable IS NULL
UNION ALL
SELECT 'reciclable IS NOT TRUE', COUNT(*) FROM material WHERE reciclable IS NOT TRUE;

SELECT nombre, tipo, reciclable
FROM material
WHERE reciclable IS NULL;
