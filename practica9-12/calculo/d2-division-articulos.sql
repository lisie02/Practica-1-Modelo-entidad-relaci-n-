-- 1.3 (b). Misma división con el divisor acotado: ¿qué productos fueron evaluados
-- por TODAS las fuentes de tipo 'Artículo científico'?
SELECT p.id_producto, p.nombre
FROM producto p
WHERE NOT EXISTS (SELECT 1
                  FROM fuente f
                  WHERE f.tipo = 'Artículo científico'
                    AND NOT EXISTS (SELECT 1
                                    FROM impacto_ambiental i
                                    WHERE i.id_producto = p.id_producto
                                      AND i.id_fuente = f.id_fuente))
ORDER BY p.id_producto;
