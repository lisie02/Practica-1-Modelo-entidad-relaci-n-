-- Pruebas del ejercicio 4.2. Todo se hace dentro de BEGIN ... ROLLBACK.
-- Termina con error si alguna comprobacion falla.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;
\pset pager off

-- Comprobacion reutilizable: ningun producto descuadrado respecto a la bitacora.
CREATE TEMP VIEW descuadres_consultas AS
SELECT p.id_producto, p.consultas_totales, COUNT(b.id_consulta) AS real
FROM producto p LEFT JOIN bitacora_consulta b ON b.id_producto = p.id_producto
GROUP BY p.id_producto, p.consultas_totales
HAVING p.consultas_totales <> COUNT(b.id_consulta);

BEGIN;

\echo '=== 4.2.1 BEFORE: rechaza mediciones de un producto desactivado'
UPDATE producto SET activo = FALSE WHERE nombre = 'Bolsa reutilizable de polipropileno';
\echo 'a) ACTUA: medicion para la bolsa desactivada -> debe rechazarse'
DO $$
BEGIN
    INSERT INTO impacto_ambiental (id_producto, id_fuente, consumo_energia)
    SELECT p.id_producto, 2, 1.0 FROM producto p WHERE p.nombre = 'Bolsa reutilizable de polipropileno';
    RAISE EXCEPTION 'FALLA: se acepto una medicion de un producto desactivado';
EXCEPTION WHEN integrity_constraint_violation THEN
    RAISE NOTICE 'OK, rechazada: %', SQLERRM;
END $$;
\echo 'b) NO DEBE ACTUAR: medicion para un producto activo (termo) -> se acepta'
INSERT INTO impacto_ambiental (id_producto, id_fuente, consumo_energia)
SELECT p.id_producto, 2, 1.0 FROM producto p WHERE p.nombre = 'Termo de acero inoxidable de 500 ml';
SELECT p.nombre, i.consumo_energia FROM impacto_ambiental i JOIN producto p USING (id_producto)
WHERE p.nombre = 'Termo de acero inoxidable de 500 ml';

\echo '=== 4.2.2 AFTER de auditoria (por renglon)'
SET LOCAL ecodata.usuario_app = 'capturista1@ejemplo.com';
\echo 'a) ACTUA: el INSERT anterior ya quedo auditado; ahora un UPDATE'
UPDATE impacto_ambiental SET consumo_energia = 1.5
WHERE id_producto = (SELECT id_producto FROM producto WHERE nombre = 'Termo de acero inoxidable de 500 ml');
SELECT operacion, id_impacto, usuario_bd, usuario_app,
       datos_anteriores->>'consumo_energia' AS energia_antes,
       datos_nuevos->>'consumo_energia'     AS energia_despues
FROM auditoria_impacto ORDER BY id_auditoria;
\echo 'b) NO DEBE ACTUAR: un UPDATE que no toca ningun renglon no deja registro (es por renglon)'
CREATE TEMP TABLE aud_antes AS SELECT COUNT(*) AS n FROM auditoria_impacto;
UPDATE impacto_ambiental SET consumo_energia = 0 WHERE id_impacto = -1;
DO $$
BEGIN
    IF (SELECT COUNT(*) FROM auditoria_impacto) <> (SELECT n FROM aud_antes) THEN
        RAISE EXCEPTION 'FALLA: la auditoria registro un UPDATE de 0 renglones';
    END IF;
    IF (SELECT COUNT(*) FROM auditoria_impacto) <> 2 THEN
        RAISE EXCEPTION 'FALLA: se esperaban 2 registros de auditoria (INSERT y UPDATE)';
    END IF;
    RAISE NOTICE 'OK: 2 registros de auditoria; el UPDATE de 0 renglones no agrego ninguno';
END $$;

\echo '=== 4.2.3 Dato derivado producto.consultas_totales (por sentencia)'
\echo 'a) ACTUA: 3 consultas nuevas al popote en UNA sentencia'
SELECT nombre, consultas_totales FROM producto WHERE nombre = 'Popote de papel';
INSERT INTO bitacora_consulta (id_producto, consultado_en, origen)
SELECT p.id_producto, TIMESTAMPTZ '2026-12-10 12:00-06', 'web'
FROM producto p, generate_series(1, 3) WHERE p.nombre = 'Popote de papel';
SELECT nombre, consultas_totales FROM producto WHERE nombre = 'Popote de papel';
\echo 'b) NO DEBE CAMBIAR el total: un UPDATE que solo cambia el canal (origen)'
UPDATE bitacora_consulta SET origen = 'api' WHERE consultado_en = TIMESTAMPTZ '2026-12-10 12:00-06';
SELECT nombre, consultas_totales FROM producto WHERE nombre = 'Popote de papel';
\echo 'c) Cambio de producto y borrado'
UPDATE bitacora_consulta SET id_producto = (SELECT id_producto FROM producto WHERE nombre = 'Termo de acero inoxidable de 500 ml')
WHERE consultado_en = TIMESTAMPTZ '2026-12-10 12:00-06';
DELETE FROM bitacora_consulta WHERE id_consulta IN (SELECT id_consulta FROM bitacora_consulta ORDER BY id_consulta LIMIT 500);
\echo 'd) Carga masiva de 100 000 renglones en una sola sentencia'
DO $$
DECLARE t0 timestamptz := clock_timestamp();
BEGIN
    INSERT INTO bitacora_consulta (id_producto, consultado_en, origen)
    SELECT 1 + (g % 10), TIMESTAMPTZ '2027-01-01 00:00-06' + g * INTERVAL '1 minute', 'web'
    FROM generate_series(1, 100000) g;
    RAISE NOTICE 'Carga de 100000 renglones con el disparador por sentencia: % ms',
        round(extract(epoch FROM clock_timestamp() - t0) * 1000);
END $$;
\echo 'Comprobacion: productos descuadrados (debe ser 0)'
SELECT COUNT(*) AS productos_descuadrados FROM descuadres_consultas;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM descuadres_consultas) THEN
        RAISE EXCEPTION 'FALLA: hay productos con consultas_totales descuadrado';
    END IF;
    RAISE NOTICE 'OK: consultas_totales cuadra con la bitacora en todos los productos';
END $$;

ROLLBACK;
\echo '--- 4.2 sin fallas'
