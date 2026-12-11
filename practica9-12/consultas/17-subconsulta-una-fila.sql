-- Tema: Subconsultas en WHERE
-- Pregunta: ¿Qué productos emiten más CO2 que el promedio de los productos medidos? (subconsulta de una sola fila)
SELECT p.nombre, i.emisiones_co2,
       (SELECT ROUND(AVG(emisiones_co2), 6) FROM impacto_ambiental) AS promedio
FROM producto p
JOIN impacto_ambiental i ON i.id_producto = p.id_producto
WHERE i.emisiones_co2 > (SELECT AVG(emisiones_co2) FROM impacto_ambiental);
