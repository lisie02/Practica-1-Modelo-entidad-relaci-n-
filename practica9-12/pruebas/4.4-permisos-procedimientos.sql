-- Pruebas del ejercicio 4.4: el rol de la aplicacion puede llamar a registrar_producto
-- pero ya no puede escribir directamente en producto.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;
\pset pager off

\echo '=== Privilegios efectivos de rol_ecodata_app'
SELECT t AS objeto,
       has_table_privilege('rol_ecodata_app', t, 'SELECT') AS puede_select,
       has_table_privilege('rol_ecodata_app', t, 'INSERT') AS puede_insert
FROM unnest(ARRAY['producto', 'producto_material', 'producto_reutilizable']) AS t;
SELECT has_function_privilege('rol_ecodata_app',
         'registrar_producto(text, text, text, text[], text)', 'EXECUTE') AS puede_execute_registrar_producto,
       has_function_privilege('rol_ecodata_consulta',
         'registrar_producto(text, text, text, text[], text)', 'EXECUTE') AS consulta_puede_execute;

BEGIN;
SET LOCAL ROLE usr_ecodata_app;
SELECT current_user AS usuario_actual;

\echo 'a) INSERT directo en producto -> debe fallar'
DO $$
BEGIN
    INSERT INTO producto (nombre, id_categoria) VALUES ('Producto directo', 1);
    RAISE EXCEPTION 'FALLA: el rol de la aplicacion pudo insertar directamente en producto';
EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE 'OK, denegado: %', SQLERRM;
END $$;

\echo 'b) CALL registrar_producto -> debe funcionar (SECURITY DEFINER)'
CALL registrar_producto('Botella de vidrio con funda de silicón', 'Productos reutilizables',
                        'reutilizable', ARRAY['Vidrio', 'Silicón']);
SELECT nombre FROM producto WHERE nombre = 'Botella de vidrio con funda de silicón';

\echo 'c) El rol de la aplicacion tampoco puede cerrar el periodo de solicitudes'
DO $$
DECLARE n INT;
BEGIN
    CALL cerrar_periodo_solicitudes(TIMESTAMPTZ '2026-06-01 00:00-06', n);
    RAISE EXCEPTION 'FALLA: el rol de la aplicacion ejecuto un procedimiento administrativo';
EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE 'OK, denegado: %', SQLERRM;
END $$;
ROLLBACK;
\echo '--- 4.4 sin fallas'
