-- Migracion 015. Origen: sql/012-permisos-solicitudes-api.sql
-- EcoData: permisos adicionales para el flujo de solicitudes de acceso.
-- Ejecutar como administrador (rol lis) en la base de datos ecodata.
-- Requiere que exista el rol ecodata_web y la tabla public.solicitud_acceso.

BEGIN;

GRANT SELECT, INSERT, UPDATE ON public.solicitud_acceso TO ecodata_web;

GRANT USAGE, SELECT ON SEQUENCE
    public.solicitud_acceso_id_solicitud_seq
TO ecodata_web;

-- La API consulta el rol del usuario y crea usuarios al aprobar solicitudes.
GRANT SELECT, INSERT ON public.usuario_ecodata TO ecodata_web;

GRANT USAGE, SELECT ON SEQUENCE
    public.usuario_ecodata_id_usuario_seq
TO ecodata_web;

-- La API crea, consulta y elimina sesiones.
GRANT SELECT, INSERT, DELETE ON public.usuario_sesion_ecodata TO ecodata_web;

GRANT USAGE, SELECT ON SEQUENCE
    public.usuario_sesion_ecodata_id_sesion_seq
TO ecodata_web;

COMMIT;
