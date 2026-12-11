-- Ejercicio 3.3. Efecto del indice idx_bitacora_consultado_en sobre bitacora_consulta.
-- Pregunta del dominio: ¿cuantas veces se consultaron fichas de productos el 15 de marzo
-- de 2026, por canal de origen?
-- Se ejecuta aparte del comando principal:
--   docker compose run --rm runner psql -X -d ecodata -f rendimiento/3.3-rendimiento.sql
\set ON_ERROR_STOP 1
SET client_min_messages = notice;
\pset pager off

\echo '=== 0. Tamano de la tabla'
SELECT COUNT(*) AS renglones,
       pg_size_pretty(pg_relation_size('bitacora_consulta')) AS tamano_tabla
FROM bitacora_consulta;

\echo '=== 1. ANTES del indice (se quita el de la migracion 021 y se actualizan estadisticas)'
DROP INDEX IF EXISTS idx_bitacora_consultado_en;
ANALYZE bitacora_consulta;
EXPLAIN (ANALYZE, BUFFERS)
SELECT origen, COUNT(*) AS consultas
FROM bitacora_consulta
WHERE consultado_en >= TIMESTAMPTZ '2026-03-15 00:00-06'
  AND consultado_en <  TIMESTAMPTZ '2026-03-16 00:00-06'
GROUP BY origen;

\echo '=== Resultado de la consulta'
SELECT origen, COUNT(*) AS consultas
FROM bitacora_consulta
WHERE consultado_en >= TIMESTAMPTZ '2026-03-15 00:00-06'
  AND consultado_en <  TIMESTAMPTZ '2026-03-16 00:00-06'
GROUP BY origen
ORDER BY origen;

\echo '=== 5a. Costo: INSERT masivo de 100 000 renglones SIN indice (se revierte)'
BEGIN;
DO $$
DECLARE t0 timestamptz := clock_timestamp();
BEGIN
    INSERT INTO bitacora_consulta (id_producto, consultado_en, origen)
    SELECT 1 + (g % 10), TIMESTAMPTZ '2027-01-01 00:00-06' + g * INTERVAL '1 minute', 'web'
    FROM generate_series(1, 100000) g;
    RAISE NOTICE 'INSERT de 100000 renglones SIN indice: % ms',
        round(extract(epoch FROM clock_timestamp() - t0) * 1000);
END $$;
ROLLBACK;
-- El INSERT revertido deja renglones muertos; VACUUM los limpia para no distorsionar la medicion.
VACUUM ANALYZE bitacora_consulta;

\echo '=== 2. Se crea el indice y se actualizan estadisticas'
\timing on
CREATE INDEX idx_bitacora_consultado_en ON bitacora_consulta (consultado_en);
\timing off
ANALYZE bitacora_consulta;

\echo '=== 2. DESPUES del indice: el mismo plan'
EXPLAIN (ANALYZE, BUFFERS)
SELECT origen, COUNT(*) AS consultas
FROM bitacora_consulta
WHERE consultado_en >= TIMESTAMPTZ '2026-03-15 00:00-06'
  AND consultado_en <  TIMESTAMPTZ '2026-03-16 00:00-06'
GROUP BY origen;

\echo '=== 4. Consulta que NO aprovecha el indice: la columna esta dentro de una funcion'
EXPLAIN (ANALYZE, BUFFERS)
SELECT origen, COUNT(*) AS consultas
FROM bitacora_consulta
WHERE date_trunc('day', consultado_en AT TIME ZONE 'America/Mexico_City') = TIMESTAMP '2026-03-15'
GROUP BY origen;

\echo '=== 4b. Tampoco conviene usarlo si el filtro abarca casi toda la tabla'
EXPLAIN (ANALYZE)
SELECT COUNT(*) FROM bitacora_consulta
WHERE consultado_en >= TIMESTAMPTZ '2026-01-15 00:00-06';

\echo '=== 5. Costo: tamano del indice'
SELECT pg_size_pretty(pg_relation_size('idx_bitacora_consultado_en')) AS tamano_indice,
       pg_size_pretty(pg_relation_size('bitacora_consulta'))          AS tamano_tabla;

\echo '=== 5b. Costo: INSERT masivo de 100 000 renglones CON indice (se revierte)'
BEGIN;
DO $$
DECLARE t0 timestamptz := clock_timestamp();
BEGIN
    INSERT INTO bitacora_consulta (id_producto, consultado_en, origen)
    SELECT 1 + (g % 10), TIMESTAMPTZ '2027-01-01 00:00-06' + g * INTERVAL '1 minute', 'web'
    FROM generate_series(1, 100000) g;
    RAISE NOTICE 'INSERT de 100000 renglones CON indice: % ms',
        round(extract(epoch FROM clock_timestamp() - t0) * 1000);
END $$;
ROLLBACK;
VACUUM ANALYZE bitacora_consulta;
