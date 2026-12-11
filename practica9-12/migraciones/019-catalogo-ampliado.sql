-- Migracion 019 (Practica 9-12). Amplia el CATALOGO de EcoData para las consultas de la Parte 3.
-- Solo agrega productos, materiales y su clasificacion (datos descriptivos).
-- NO agrega mediciones de impacto ambiental: como se decidio en la Practica 4, solo se registran
-- mediciones verificadas en una fuente. Por eso estos productos quedan SIN impacto registrado,
-- y precios y vida util quedan en NULL (desconocidos), salvo donde el dato es parte del nombre.

BEGIN;

INSERT INTO material (nombre, descripcion, tipo, reciclable) VALUES
  ('Poliestireno expandido', 'Unicel: espuma de poliestireno usada en vasos y charolas.', 'Plástico', FALSE),
  ('Polipropileno',          'Plástico usado en bolsas reutilizables y tapas.',          'Plástico', TRUE),
  ('Papel',                  'Celulosa usada en popotes y empaques.',                    'Celulosa', TRUE),
  ('Silicón',                'Elastómero usado en tapas y empaques de botellas.',        'Elastómero', NULL);

INSERT INTO producto (nombre, marca, id_categoria)
SELECT v.nombre, v.marca, c.id_categoria
FROM (VALUES
  ('Botella reutilizable de acero inoxidable de 750 ml', NULL,        'Productos reutilizables'),
  ('Termo de acero inoxidable de 500 ml',                NULL,        'Productos reutilizables'),
  ('Botella de vidrio retornable de 500 ml',              'Coca-Cola', 'Productos reutilizables'),
  ('Bolsa reutilizable de polipropileno',                 NULL,        'Productos reutilizables'),
  ('Vaso desechable de PET de 500 ml',                    NULL,        'Productos desechables'),
  ('Vaso desechable de unicel de 250 ml',                 NULL,        'Productos desechables'),
  ('Popote de papel',                                     NULL,        'Productos desechables')
) AS v(nombre, marca, categoria)
JOIN categoria c ON c.nombre = v.categoria;

-- Un producto puede tener varios materiales (por ejemplo, el termo: acero y tapa de silicón).
INSERT INTO producto_material (id_producto, id_material)
SELECT p.id_producto, m.id_material
FROM (VALUES
  ('Botella reutilizable de acero inoxidable de 750 ml', 'Acero inoxidable'),
  ('Botella reutilizable de acero inoxidable de 750 ml', 'Polipropileno'),
  ('Termo de acero inoxidable de 500 ml',                'Acero inoxidable'),
  ('Termo de acero inoxidable de 500 ml',                'Silicón'),
  ('Botella de vidrio retornable de 500 ml',             'Vidrio'),
  ('Bolsa reutilizable de polipropileno',                'Polipropileno'),
  ('Vaso desechable de PET de 500 ml',                   'PET'),
  ('Vaso desechable de unicel de 250 ml',                'Poliestireno expandido'),
  ('Popote de papel',                                    'Papel')
) AS v(producto, material)
JOIN producto p ON p.nombre = v.producto
JOIN material m ON m.nombre = v.material;

-- Jerarquia ISA: cada producto nuevo en su subtipo (datos de uso, sin cifras inventadas).
INSERT INTO producto_reutilizable (id_producto, requiere_mantenimiento)
SELECT id_producto, TRUE FROM producto
WHERE nombre IN ('Botella reutilizable de acero inoxidable de 750 ml',
                 'Termo de acero inoxidable de 500 ml',
                 'Botella de vidrio retornable de 500 ml',
                 'Bolsa reutilizable de polipropileno');

INSERT INTO producto_desechable (id_producto, genera_residuos)
SELECT id_producto, TRUE FROM producto
WHERE nombre IN ('Vaso desechable de PET de 500 ml',
                 'Vaso desechable de unicel de 250 ml',
                 'Popote de papel');

COMMIT;
