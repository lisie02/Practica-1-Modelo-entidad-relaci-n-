-- A3. ¿Cuántas alertas de cada criterio de anomalía (C1 costo, C2 retraso, C3 inconsistencia)
-- hubo cada año, y qué parte del total de cada criterio representa ese año?
-- Dimensión: tiempo (año). Ventana: SUM() OVER (PARTITION BY criterio).
WITH alertas AS (
    SELECT t.anio, 'C1 desviación de costo' AS criterio, COUNT(*) FILTER (WHERE a.c1_desviacion_costo) AS n
    FROM warehouse.v_anomalias_deteccion a JOIN warehouse.dim_tiempo t ON t.tiempo_key = a.tiempo_key
    GROUP BY t.anio
    UNION ALL
    SELECT t.anio, 'C2 retraso', COUNT(*) FILTER (WHERE a.c2_retraso)
    FROM warehouse.v_anomalias_deteccion a JOIN warehouse.dim_tiempo t ON t.tiempo_key = a.tiempo_key
    GROUP BY t.anio
    UNION ALL
    SELECT t.anio, 'C3 inconsistencia', COUNT(*) FILTER (WHERE a.c3_inconsistencia)
    FROM warehouse.v_anomalias_deteccion a JOIN warehouse.dim_tiempo t ON t.tiempo_key = a.tiempo_key
    GROUP BY t.anio
)
SELECT criterio, anio, n AS alertas,
       SUM(n) OVER (PARTITION BY criterio)                               AS total_criterio,
       ROUND(100.0 * n / NULLIF(SUM(n) OVER (PARTITION BY criterio), 0), 1) AS pct_del_criterio
FROM alertas
ORDER BY criterio, anio;
