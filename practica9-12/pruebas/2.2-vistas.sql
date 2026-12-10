-- Pruebas del ejercicio 2.2. Termina con error si alguna comprobacion falla.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

\echo '--- 2.2.1 Vista de reporte: reunion de 6 tablas en una sola consulta'
SELECT producto, material, fuente, emisiones_co2, nivel_impacto
FROM vista_reporte_impacto
ORDER BY emisiones_co2 DESC;

\echo '--- 2.2.2 Vista de seguridad, como usr_ecodata_consulta (rol de consulta de la Practica 4)'
SET ROLE usr_ecodata_consulta;
SELECT current_user AS usuario_actual;
\echo 'a) Puede leer la vista (sin correo ni password_hash):'
SELECT * FROM vista_usuarios_publica ORDER BY id_usuario;
\echo 'b) No puede leer la tabla original:'
DO $$
BEGIN
    PERFORM 1 FROM usuario_ecodata;
    RAISE EXCEPTION 'FALLA: el rol de consulta pudo leer usuario_ecodata';
EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE 'OK: permiso denegado sobre usuario_ecodata (%)', SQLERRM;
END $$;
RESET ROLE;

\echo '--- 2.2.3 Vista actualizable con WITH CHECK OPTION (todo se revierte al final)'
BEGIN;
\echo 'a) UPDATE a traves de la vista: PostgreSQL lo acepta y cambia la tabla material'
UPDATE vista_materiales_reciclables SET tipo = 'Plástico (PET)' WHERE nombre = 'PET';
SELECT id_material, nombre, tipo FROM material WHERE nombre = 'PET';
\echo 'b) INSERT de un material NO reciclable: lo rechaza WITH CHECK OPTION'
DO $$
BEGIN
    INSERT INTO vista_materiales_reciclables (nombre, tipo, reciclable)
    VALUES ('Unicel', 'Plástico', FALSE);
    RAISE EXCEPTION 'FALLA: la vista acepto un material no reciclable';
EXCEPTION WHEN with_check_option_violation THEN
    RAISE NOTICE 'OK: rechazado por WITH CHECK OPTION (%)', SQLERRM;
END $$;
\echo 'c) La vista de reporte (6 tablas) NO es actualizable'
DO $$
BEGIN
    UPDATE vista_reporte_impacto SET nivel_impacto = 'Bajo (caso nacional)';
    RAISE EXCEPTION 'FALLA: se pudo actualizar la vista de reporte';
EXCEPTION WHEN object_not_in_prerequisite_state OR feature_not_supported THEN
    RAISE NOTICE 'OK: % (SQLSTATE %)', SQLERRM, SQLSTATE;
END $$;
ROLLBACK;
\echo '--- 2.2 sin fallas'
