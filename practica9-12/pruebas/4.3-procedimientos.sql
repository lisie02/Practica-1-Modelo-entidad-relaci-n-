-- Pruebas del ejercicio 4.3: una llamada exitosa y una rechazada, con conteos antes y despues.
-- Todo se revierte al final para no alterar los datos de las demas pruebas.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;
\pset pager off

CREATE TEMP VIEW conteos AS
SELECT (SELECT COUNT(*) FROM producto)              AS producto,
       (SELECT COUNT(*) FROM producto_material)     AS producto_material,
       (SELECT COUNT(*) FROM producto_reutilizable) AS producto_reutilizable,
       (SELECT COUNT(*) FROM producto_desechable)   AS producto_desechable;

BEGIN;
\echo '=== Conteos ANTES'
SELECT * FROM conteos;

\echo '=== 1) Llamada EXITOSA: termo con dos materiales'
CALL registrar_producto('Termo de acero inoxidable de 1 litro', 'Productos reutilizables',
                        'reutilizable', ARRAY['Acero inoxidable', 'Silicón']);
\echo '=== Conteos DESPUES de la llamada exitosa (producto +1, producto_material +2, reutilizable +1)'
SELECT * FROM conteos;
CREATE TEMP TABLE tras_exito AS SELECT * FROM conteos;

\echo '=== 2) Llamada RECHAZADA: un material que no existe (Bambú)'
\echo '   Si el procedimiento ya hubiera escrito el producto, el error lo deshace.'
DO $$
BEGIN
    CALL registrar_producto('Cepillo de dientes de bambú', 'Productos desechables',
                            'desechable', ARRAY['Bambú', 'Polipropileno']);
    RAISE EXCEPTION 'FALLA: se registro un producto con un material inexistente';
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM LIKE 'FALLA%' THEN RAISE; END IF;
    RAISE NOTICE 'OK, rechazada: %', SQLERRM;
END $$;
\echo '=== 3) Llamada RECHAZADA: tipo incoherente con la categoria'
DO $$
BEGIN
    CALL registrar_producto('Vaso de vidrio', 'Productos desechables', 'reutilizable', ARRAY['Vidrio']);
    RAISE EXCEPTION 'FALLA: se acepto un reutilizable en la categoria de desechables';
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM LIKE 'FALLA%' THEN RAISE; END IF;
    RAISE NOTICE 'OK, rechazada: %', SQLERRM;
END $$;
\echo '=== Conteos DESPUES de las llamadas rechazadas (deben ser iguales a los de tras la exitosa)'
SELECT * FROM conteos;
DO $$
BEGIN
    IF (SELECT row(c.*)::text FROM conteos c) <> (SELECT row(t.*)::text FROM tras_exito t) THEN
        RAISE EXCEPTION 'FALLA: una llamada rechazada dejo cambios en la base';
    END IF;
    RAISE NOTICE 'OK: las llamadas rechazadas no cambiaron ningun conteo';
END $$;

\echo '=== 4) cerrar_periodo_solicitudes (version en procedimiento del ejercicio 2.4)'
SELECT (SELECT COUNT(*) FROM solicitud_acceso) AS activas, (SELECT COUNT(*) FROM solicitud_acceso_historico) AS historico;
CALL cerrar_periodo_solicitudes(TIMESTAMPTZ '2026-06-01 00:00-06');
SELECT (SELECT COUNT(*) FROM solicitud_acceso) AS activas, (SELECT COUNT(*) FROM solicitud_acceso_historico) AS historico;
\echo '   Rechazada: fecha de corte futura'
DO $$
DECLARE n INT;
BEGIN
    CALL cerrar_periodo_solicitudes(now() + INTERVAL '1 year', n);
    RAISE EXCEPTION 'FALLA: se acepto una fecha de corte futura';
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM LIKE 'FALLA%' THEN RAISE; END IF;
    RAISE NOTICE 'OK, rechazada: %', SQLERRM;
END $$;

ROLLBACK;
\echo '--- 4.3 sin fallas'
