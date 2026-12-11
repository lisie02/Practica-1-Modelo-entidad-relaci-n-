-- Tema: Funciones agregadas
-- Pregunta: ¿Cuál es el CO2 mínimo, máximo, total y promedio por producto, y cómo cambia el promedio si los productos sin medición cuentan como 0?
SELECT COUNT(*)                          AS productos,
       COUNT(i.emisiones_co2)            AS con_medicion,
       MIN(i.emisiones_co2)              AS minimo,
       MAX(i.emisiones_co2)              AS maximo,
       SUM(i.emisiones_co2)              AS total,
       ROUND(AVG(i.emisiones_co2), 4)    AS promedio_ignora_nulos,
       ROUND(AVG(COALESCE(i.emisiones_co2, 0)), 4) AS promedio_nulos_como_cero
FROM producto p
LEFT JOIN impacto_ambiental i ON i.id_producto = p.id_producto;
