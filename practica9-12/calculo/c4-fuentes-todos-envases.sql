-- C4 (∀ → NOT EXISTS ... NOT EXISTS). ¿Qué fuentes reportan el impacto de TODOS los
-- productos de la categoría 'Envases para bebidas'?
-- "No existe un envase del que la fuente no tenga un registro de impacto."
SELECT f.nombre
FROM fuente f
WHERE NOT EXISTS (
        SELECT 1
        FROM producto p
        JOIN categoria c ON c.id_categoria = p.id_categoria
        WHERE c.nombre = 'Envases para bebidas'
          AND NOT EXISTS (SELECT 1
                          FROM impacto_ambiental i
                          WHERE i.id_fuente = f.id_fuente
                            AND i.id_producto = p.id_producto))
ORDER BY f.nombre;
