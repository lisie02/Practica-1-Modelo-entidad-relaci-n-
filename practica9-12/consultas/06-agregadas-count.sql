-- Tema: Funciones agregadas
-- Pregunta: ¿Cuántos productos hay, cuántos tienen marca, cuántos precio, y cuántas marcas distintas?
SELECT COUNT(*)                  AS productos,
       COUNT(marca)              AS con_marca,
       COUNT(DISTINCT marca)     AS marcas_distintas,
       COUNT(precio_aproximado)  AS con_precio,
       MIN(precio_aproximado)    AS precio_minimo,
       MAX(precio_aproximado)    AS precio_maximo
FROM producto;
