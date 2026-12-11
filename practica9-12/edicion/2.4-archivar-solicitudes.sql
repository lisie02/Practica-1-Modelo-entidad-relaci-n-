-- Ejercicio 2.4. Edicion de valores en lote dentro de una transaccion.
-- Situacion real de EcoData: la tabla solicitud_acceso crece con cada registro en la web.
-- Cada semestre se cierra el periodo:
--   1) UPDATE: las solicitudes que siguen 'pendiente' desde antes del corte se rechazan
--      por vencidas (nadie las reviso a tiempo).
--   2) INSERT desde una consulta: las solicitudes ya resueltas de antes del corte se copian
--      a solicitud_acceso_historico.
--   3) DELETE con subconsulta: se borran de solicitud_acceso las que ya estan en el historico.
-- Si algo falla, ROLLBACK automatico (ON_ERROR_STOP) y la base queda como estaba.
\set ON_ERROR_STOP 1
\set corte '2026-06-01 00:00-06'
SET client_min_messages = notice;

BEGIN;

\echo '=== ANTES'
CREATE TEMP TABLE conteo_antes ON COMMIT DROP AS
SELECT (SELECT count(*) FROM solicitud_acceso)            AS activas,
       (SELECT count(*) FROM solicitud_acceso_historico)  AS historico,
       (SELECT count(*) FROM solicitud_acceso)
     + (SELECT count(*) FROM solicitud_acceso_historico)  AS total;
SELECT * FROM conteo_antes;
SELECT estado, (fecha_solicitud < :'corte') AS antes_del_corte, count(*)
FROM solicitud_acceso GROUP BY 1, 2 ORDER BY 1, 2;

\echo '=== 1) UPDATE: pendientes vencidas -> rechazada'
UPDATE solicitud_acceso
SET estado         = 'rechazada',
    fecha_revision = :'corte',
    observaciones  = 'Vencida: sin revision antes del cierre del periodo'
WHERE estado = 'pendiente'
  AND fecha_solicitud < :'corte';

\echo '=== 2) INSERT ... SELECT: copia al historico las resueltas antes del corte'
INSERT INTO solicitud_acceso_historico
      (id_solicitud, nombre, correo, motivo, estado, fecha_solicitud,
       revisado_por, fecha_revision, observaciones)
SELECT id_solicitud, nombre, correo, motivo, estado, fecha_solicitud,
       revisado_por, fecha_revision, observaciones
FROM solicitud_acceso
WHERE estado IN ('aprobada', 'rechazada')
  AND fecha_solicitud < :'corte';

\echo '=== 3) DELETE con subconsulta: quita de la tabla activa lo que ya esta archivado'
DELETE FROM solicitud_acceso
WHERE id_solicitud IN (SELECT id_solicitud FROM solicitud_acceso_historico);

\echo '=== DESPUES'
SELECT (SELECT count(*) FROM solicitud_acceso)            AS activas,
       (SELECT count(*) FROM solicitud_acceso_historico)  AS historico,
       (SELECT count(*) FROM solicitud_acceso)
     + (SELECT count(*) FROM solicitud_acceso_historico)  AS total;

\echo '=== VERIFICACION: ningun renglon perdido ni duplicado'
DO $$
DECLARE
    v_antes      bigint;
    v_despues    bigint;
    v_en_ambas   bigint;
BEGIN
    SELECT total INTO v_antes FROM conteo_antes;
    SELECT (SELECT count(*) FROM solicitud_acceso)
         + (SELECT count(*) FROM solicitud_acceso_historico) INTO v_despues;
    SELECT count(*) INTO v_en_ambas
    FROM solicitud_acceso a JOIN solicitud_acceso_historico h USING (id_solicitud);

    IF v_antes <> v_despues THEN
        RAISE EXCEPTION 'FALLA: habia % renglones y ahora hay %', v_antes, v_despues;
    END IF;
    IF v_en_ambas > 0 THEN
        RAISE EXCEPTION 'FALLA: % solicitudes quedaron duplicadas', v_en_ambas;
    END IF;
    RAISE NOTICE 'OK: % renglones antes = % despues; 0 duplicados', v_antes, v_despues;
END $$;

COMMIT;
