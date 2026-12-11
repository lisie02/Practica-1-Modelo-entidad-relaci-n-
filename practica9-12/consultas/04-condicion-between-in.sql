-- Tema: Condiciones
-- Pregunta: ¿Qué solicitudes de acceso del primer semestre de 2026 siguen pendientes o fueron rechazadas?
SELECT id_solicitud, correo, estado, fecha_solicitud::date AS fecha
FROM solicitud_acceso
WHERE fecha_solicitud BETWEEN TIMESTAMPTZ '2026-01-01 00:00-06' AND TIMESTAMPTZ '2026-06-30 23:59:59-06'
  AND estado IN ('pendiente', 'rechazada')
ORDER BY fecha_solicitud;
