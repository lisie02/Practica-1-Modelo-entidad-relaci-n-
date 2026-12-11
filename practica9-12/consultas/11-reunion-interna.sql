-- Tema: Reunión
-- Pregunta: ¿Qué productos tienen impacto medido y cuánto CO2 emiten? (reunión interna)
SELECT p.nombre AS producto, i.emisiones_co2, i.nivel_impacto
FROM producto p
INNER JOIN impacto_ambiental i ON i.id_producto = p.id_producto
ORDER BY i.emisiones_co2;
