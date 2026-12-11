-- Tema: Consultas analíticas
-- Pregunta: ¿Cómo se clasifican los productos medidos por CO2 y qué porcentaje del total aporta cada uno? (RANK y SUM OVER)
SELECT p.nombre,
       i.emisiones_co2,
       RANK() OVER (ORDER BY i.emisiones_co2 DESC)                       AS lugar,
       ROUND(100 * i.emisiones_co2 / SUM(i.emisiones_co2) OVER (), 1)    AS porcentaje_del_total
FROM producto p
JOIN impacto_ambiental i ON i.id_producto = p.id_producto
ORDER BY lugar;
