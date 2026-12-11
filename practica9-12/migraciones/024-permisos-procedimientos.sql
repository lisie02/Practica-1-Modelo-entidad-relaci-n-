-- Migracion 024 (Practica 9-12, ejercicio 4.4). El rol de la aplicacion ya no escribe
-- directamente en las tablas del catalogo de productos: lo hace solo a traves de
-- registrar_producto, que valida los datos y escribe las tres tablas juntas.

BEGIN;

REVOKE INSERT, UPDATE, DELETE ON public.producto, public.producto_material
       FROM rol_ecodata_app;

GRANT EXECUTE ON PROCEDURE public.registrar_producto(TEXT, TEXT, TEXT, TEXT[], TEXT)
      TO rol_ecodata_app;

-- El cierre de periodo es una tarea administrativa.
GRANT EXECUTE ON PROCEDURE public.cerrar_periodo_solicitudes(TIMESTAMPTZ, INT)
      TO rol_ecodata_admin;

COMMIT;
