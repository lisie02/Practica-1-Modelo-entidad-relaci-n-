-- Migracion 020 (Practica 9-12, ejercicio 3.3). Bitacora de consultas de la web de EcoData.
-- Cada vez que alguien abre la ficha de un producto en la web, server.js podria registrar
-- un renglon aqui. Para medir rendimiento se generan 120 000 renglones SINTETICOS
-- (setseed fija: siempre los mismos) repartidos en 2026 entre los productos y usuarios.

BEGIN;

CREATE TABLE public.bitacora_consulta (
    id_consulta   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_producto   INT NOT NULL REFERENCES public.producto(id_producto) ON DELETE CASCADE,
    id_usuario    BIGINT REFERENCES public.usuario_ecodata(id_usuario) ON DELETE SET NULL,
    consultado_en TIMESTAMPTZ NOT NULL,
    origen        VARCHAR(10) NOT NULL CHECK (origen IN ('web', 'movil', 'api'))
);

SELECT setseed(0.2027);

INSERT INTO public.bitacora_consulta (id_producto, id_usuario, consultado_en, origen)
SELECT p.ids[1 + floor(random() * array_length(p.ids, 1))::int],
       CASE WHEN random() < 0.7 THEN NULL                       -- 70 % visitantes sin sesion
            ELSE u.ids[1 + floor(random() * array_length(u.ids, 1))::int] END,
       TIMESTAMPTZ '2026-01-01 00:00-06' + random() * INTERVAL '365 days',
       (ARRAY['web', 'web', 'web', 'movil', 'api'])[1 + floor(random() * 5)::int]
FROM generate_series(1, 120000) AS g(n)
CROSS JOIN (SELECT array_agg(id_producto ORDER BY id_producto) AS ids FROM public.producto) p
CROSS JOIN (SELECT array_agg(id_usuario  ORDER BY id_usuario)  AS ids FROM public.usuario_ecodata) u;

COMMIT;
