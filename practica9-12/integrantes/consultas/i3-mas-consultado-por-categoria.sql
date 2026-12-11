-- Integrante (Lis Suárez). I3: En cada categoría, ¿qué producto es el más consultado en la web?
-- (correlacionada; conserva empates)
SELECT c.nombre AS categoria, p.nombre AS producto, p.consultas_totales
FROM producto p
JOIN categoria c ON c.id_categoria = p.id_categoria
WHERE p.consultas_totales = (SELECT MAX(p2.consultas_totales)
                             FROM producto p2
                             WHERE p2.id_categoria = p.id_categoria)
ORDER BY c.nombre;
