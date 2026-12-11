-- Q4. Energia promedio y total de CO2 reportados por fuente.
SELECT f.nombre AS fuente,
       COUNT(*)                AS registros,
       AVG(i.consumo_energia)  AS energia_promedio,
       SUM(i.emisiones_co2)    AS co2_total
FROM impacto_ambiental i
JOIN fuente f ON f.id_fuente = i.id_fuente
GROUP BY f.nombre
ORDER BY f.nombre;
