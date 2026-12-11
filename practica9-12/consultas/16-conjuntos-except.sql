-- Tema: Operaciones de conjuntos
-- Pregunta: ¿Qué solicitantes todavía no tienen cuenta de usuario? (EXCEPT)
SELECT LOWER(correo) AS correo FROM solicitud_acceso
EXCEPT
SELECT LOWER(correo) FROM usuario_ecodata
ORDER BY correo;
