-- 1.3 (a). División de P6-8: ¿qué productos fueron evaluados por TODAS las fuentes?
SELECT p.id_producto, p.nombre
FROM producto p
WHERE NOT EXISTS (SELECT 1
                  FROM fuente f
                  WHERE NOT EXISTS (SELECT 1
                                    FROM impacto_ambiental i
                                    WHERE i.id_producto = p.id_producto
                                      AND i.id_fuente = f.id_fuente))
ORDER BY p.id_producto;
