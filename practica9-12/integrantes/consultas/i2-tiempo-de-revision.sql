-- Integrante (Lis Suárez). I2: ¿Cuántas solicitudes resolvió cada revisor por decisión y cuántos
-- días tardó en promedio? Cuenta también las ya archivadas (tabla activa UNION ALL histórico).
SELECT u.nombre AS revisor, t.estado,
       COUNT(*) AS solicitudes,
       ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_revision - t.fecha_solicitud)) / 86400), 1) AS dias_promedio
FROM (SELECT revisado_por, estado, fecha_solicitud, fecha_revision FROM solicitud_acceso
      UNION ALL
      SELECT revisado_por, estado, fecha_solicitud, fecha_revision FROM solicitud_acceso_historico) t
JOIN usuario_ecodata u ON u.id_usuario = t.revisado_por
WHERE t.estado IN ('aprobada', 'rechazada')
GROUP BY u.nombre, t.estado
ORDER BY t.estado;
