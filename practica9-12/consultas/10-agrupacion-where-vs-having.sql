-- Tema: Agrupación
-- Pregunta: Entre las solicitudes presentadas en 2026, ¿qué estados tienen al menos 2? (WHERE filtra renglones, HAVING filtra grupos)
SELECT estado, COUNT(*) AS solicitudes
FROM solicitud_acceso
WHERE fecha_solicitud >= TIMESTAMPTZ '2026-01-01 00:00-06'
GROUP BY estado
HAVING COUNT(*) >= 2
ORDER BY estado;
