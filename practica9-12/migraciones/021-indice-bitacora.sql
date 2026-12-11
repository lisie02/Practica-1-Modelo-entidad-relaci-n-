-- Migracion 021 (Practica 9-12, ejercicio 3.3). Indice para buscar consultas por fecha.
-- El efecto se mide en rendimiento.md con rendimiento/3.3-rendimiento.sql.
CREATE INDEX idx_bitacora_consultado_en ON public.bitacora_consulta (consultado_en);
ANALYZE public.bitacora_consulta;
