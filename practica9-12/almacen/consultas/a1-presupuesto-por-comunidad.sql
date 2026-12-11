-- A1. ¿Cuánto presupuesto y cuántas obras tiene cada comunidad, y en qué lugar queda?
-- Dimensión: región (comunidad). Ventana: RANK() y SUM() OVER ().
-- Presupuesto de cada obra = presupuesto_total de su último mes en fact_obra_mensual.
WITH ultimo_mes AS (
    SELECT DISTINCT ON (f.obra_key) f.obra_key, f.presupuesto_total
    FROM warehouse.fact_obra_mensual f
    ORDER BY f.obra_key, f.tiempo_key DESC
)
SELECT r.comunidad,
       COUNT(*)                                                AS obras,
       SUM(u.presupuesto_total)                                AS presupuesto,
       RANK() OVER (ORDER BY SUM(u.presupuesto_total) DESC)    AS lugar,
       ROUND(100 * SUM(u.presupuesto_total) / SUM(SUM(u.presupuesto_total)) OVER (), 2) AS porcentaje,
       SUM(SUM(u.presupuesto_total)) OVER ()                   AS presupuesto_total_municipio,
       COUNT(*) OVER ()                                        AS comunidades
FROM ultimo_mes u
JOIN warehouse.dim_obra o   ON o.obra_key = u.obra_key
JOIN warehouse.dim_region r ON r.region_key = o.region_key
GROUP BY r.comunidad
ORDER BY lugar, r.comunidad
LIMIT 10;
