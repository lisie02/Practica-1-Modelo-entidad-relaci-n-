-- A2. ¿Cuántos registros obra-mes hay por trimestre, cuántos con retraso, y cuántos van acumulados?
-- Dimensión: tiempo (año y trimestre). Ventana: SUM() OVER (ORDER BY ...) acumulado.
SELECT t.anio, t.trimestre,
       COUNT(*)                                              AS registros_obra_mes,
       COUNT(*) FILTER (WHERE f.tiene_retraso)               AS con_retraso,
       ROUND(100.0 * COUNT(*) FILTER (WHERE f.tiene_retraso) / COUNT(*), 1) AS pct_retraso,
       SUM(COUNT(*)) OVER (ORDER BY t.anio, t.trimestre)     AS acumulado
FROM warehouse.fact_obra_mensual f
JOIN warehouse.dim_tiempo t ON t.tiempo_key = f.tiempo_key
GROUP BY t.anio, t.trimestre
ORDER BY t.anio, t.trimestre;
