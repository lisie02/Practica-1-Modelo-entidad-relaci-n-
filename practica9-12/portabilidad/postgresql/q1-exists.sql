-- C2 (∃ → EXISTS). ¿Qué productos tienen al menos un registro de impacto con más de 0.3 kg de CO2?
SELECT p.nombre
FROM producto p
WHERE EXISTS (SELECT 1
              FROM impacto_ambiental i
              WHERE i.id_producto = p.id_producto
                AND i.emisiones_co2 > 0.3)
ORDER BY p.nombre;
