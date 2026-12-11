-- Q5. Materiales de tipo 'plastico' escrito sin acento y en minusculas, como lo teclearia
-- un usuario en el buscador de la web.
SELECT nombre, tipo
FROM material
WHERE tipo = 'plastico';
