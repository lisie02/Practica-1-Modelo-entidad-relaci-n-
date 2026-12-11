-- Tema: Subconsultas correlacionadas
-- Pregunta: ¿Qué usuarios tenían al menos una sesión vigente el 10 de diciembre de 2026 a mediodía? (EXISTS)
SELECT u.nombre, u.rol
FROM usuario_ecodata u
WHERE EXISTS (SELECT 1
              FROM usuario_sesion_ecodata s
              WHERE s.id_usuario = u.id_usuario
                AND TIMESTAMPTZ '2026-12-10 12:00-06' BETWEEN s.creada_en AND s.expira_en)
ORDER BY u.nombre;
