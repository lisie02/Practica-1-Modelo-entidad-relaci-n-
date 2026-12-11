-- Integrante (Lis Suárez). I1: ¿Qué usuarios registrados nunca han iniciado sesión?
SELECT u.nombre, u.rol, u.activo
FROM usuario_ecodata u
WHERE NOT EXISTS (SELECT 1
                  FROM usuario_sesion_ecodata s
                  WHERE s.id_usuario = u.id_usuario)
ORDER BY u.nombre;
