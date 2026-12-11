-- Tema: Consultas analíticas
-- Pregunta: ¿Cuántas solicitudes de acceso llegaron cada trimestre, cuántas van acumuladas y cuánto cambió respecto al trimestre anterior? (SUM OVER y LAG)
SELECT trimestre,
       solicitudes,
       SUM(solicitudes) OVER (ORDER BY trimestre)            AS acumuladas,
       solicitudes - LAG(solicitudes) OVER (ORDER BY trimestre) AS cambio
FROM (SELECT to_char(fecha_solicitud AT TIME ZONE 'America/Mexico_City', 'YYYY-"T"Q') AS trimestre,
             COUNT(*) AS solicitudes
      FROM solicitud_acceso
      GROUP BY 1) t
ORDER BY trimestre;
