-- Migracion 016 (Practica 9-12). Datos de prueba para la parte web de EcoData:
-- usuarios, sesiones y solicitudes de acceso.
-- Todas las personas y correos son FICTICIOS (dominio reservado ejemplo.com) y los
-- password_hash / token_hash no corresponden a ninguna contrasena ni sesion real.
-- Las fechas son fijas para que los resultados no dependan del dia de ejecucion.

BEGIN;

INSERT INTO public.usuario_ecodata (nombre, correo, password_hash, fecha_registro, activo, rol)
VALUES
  ('Administradora EcoData', 'admin@ejemplo.com',       'hash-de-prueba-no-valido', '2025-09-01 10:00-06', TRUE,  'admin'),
  ('Capturista Uno',         'capturista1@ejemplo.com', 'hash-de-prueba-no-valido', '2025-10-15 09:30-06', TRUE,  'capturista'),
  ('Capturista Dos',         'capturista2@ejemplo.com', 'hash-de-prueba-no-valido', '2025-11-20 12:00-06', TRUE,  'capturista'),
  ('Capturista Tres',        'capturista3@ejemplo.com', 'hash-de-prueba-no-valido', '2026-02-03 16:45-06', TRUE,  'capturista'),
  ('Capturista Cuatro',      'capturista4@ejemplo.com', 'hash-de-prueba-no-valido', '2026-10-05 11:10-06', FALSE, 'capturista');

-- Sesiones: el token_hash es un texto de 64 caracteres generado con md5 (no es un token real).
INSERT INTO public.usuario_sesion_ecodata (id_usuario, token_hash, creada_en, expira_en)
SELECT u.id_usuario,
       md5(u.correo || s.creada) || md5(s.creada || u.correo),
       s.creada::timestamptz,
       s.creada::timestamptz + INTERVAL '7 days'
FROM (VALUES
        ('admin@ejemplo.com',       '2026-11-28 09:00-06'),
        ('admin@ejemplo.com',       '2026-12-08 09:00-06'),
        ('capturista1@ejemplo.com', '2026-03-10 10:00-06'),
        ('capturista2@ejemplo.com', '2026-12-05 18:20-06'),
        ('capturista3@ejemplo.com', '2026-07-21 08:15-06')
     ) AS s(correo, creada)
JOIN public.usuario_ecodata u ON u.correo = s.correo;

-- Solicitudes de acceso en distintos estados y fechas.
-- Las revisadas las revisa la administradora.
INSERT INTO public.solicitud_acceso
       (nombre, correo, motivo, password_hash, estado, fecha_solicitud,
        revisado_por, fecha_revision, observaciones)
SELECT s.nombre, s.correo, s.motivo, 'hash-de-prueba-no-valido', s.estado,
       s.fecha_solicitud::timestamptz,
       CASE WHEN s.estado <> 'pendiente' THEN a.id_usuario END,
       s.fecha_revision::timestamptz,
       s.observaciones
FROM (VALUES
  ('Capturista Uno',    'capturista1@ejemplo.com', 'Captura de datos de envases',      'aprobada',  '2025-10-10 09:00-06', '2025-10-15 09:00-06', NULL),
  ('Capturista Dos',    'capturista2@ejemplo.com', 'Servicio social',                  'aprobada',  '2025-11-18 11:00-06', '2025-11-20 11:30-06', NULL),
  ('Persona Rechazada', 'rechazada1@ejemplo.com',  'Sin motivo claro',                 'rechazada', '2025-12-01 13:00-06', '2025-12-03 10:00-06', 'Motivo insuficiente'),
  ('Capturista Tres',   'capturista3@ejemplo.com', 'Tesis sobre empaques',             'aprobada',  '2026-01-30 17:00-06', '2026-02-03 16:00-06', NULL),
  ('Persona Olvidada',  'pendiente1@ejemplo.com',  'Consulta para un reportaje',       'pendiente', '2026-02-14 10:00-06', NULL,                  NULL),
  ('Persona Antigua',   'pendiente2@ejemplo.com',  'Proyecto escolar',                 'pendiente', '2026-04-22 12:30-06', NULL,                  NULL),
  ('Capturista Cuatro', 'capturista4@ejemplo.com', 'Voluntariado ambiental',           'aprobada',  '2026-10-01 08:00-06', '2026-10-05 11:00-06', NULL),
  ('Persona Reciente',  'rechazada2@ejemplo.com',  'Prueba',                           'rechazada', '2026-10-20 09:45-06', '2026-10-21 10:00-06', 'Correo duplicado'),
  ('Persona Nueva',     'pendiente3@ejemplo.com',  'Investigacion sobre latas',        'pendiente', '2026-11-25 15:00-06', NULL,                  NULL),
  ('Persona Nueva Dos', 'pendiente4@ejemplo.com',  'Comparar envases para su negocio', 'pendiente', '2026-12-02 19:10-06', NULL,                  NULL)
) AS s(nombre, correo, motivo, estado, fecha_solicitud, fecha_revision, observaciones)
CROSS JOIN (SELECT id_usuario FROM public.usuario_ecodata WHERE correo = 'admin@ejemplo.com') a;

COMMIT;
