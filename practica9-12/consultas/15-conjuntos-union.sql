-- Tema: Operaciones de conjuntos
-- Pregunta: ¿Cuántas personas distintas han tenido contacto con EcoData, ya sea como usuarios o como solicitantes? (UNION)
SELECT COUNT(*) AS personas_distintas
FROM (SELECT LOWER(correo) AS correo FROM usuario_ecodata
      UNION
      SELECT LOWER(correo) FROM solicitud_acceso) t;

SELECT (SELECT COUNT(*) FROM usuario_ecodata)  AS usuarios,
       (SELECT COUNT(*) FROM solicitud_acceso) AS solicitudes;
