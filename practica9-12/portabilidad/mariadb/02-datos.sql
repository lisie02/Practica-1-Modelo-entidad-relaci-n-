-- Ejercicio 2.3. Datos de EcoData exportados desde PostgreSQL con los mismos ids.

-- Generado con: COPY ... TO STDOUT WITH CSV en PostgreSQL y convertido a INSERT.

SET NAMES utf8mb4;
USE ecodata;

INSERT INTO categoria (id_categoria,nombre,descripcion) VALUES
  (1, 'Envases para bebidas', 'Envases utilizados para contener bebidas.'),
  (2, 'Productos reutilizables', 'Productos diseñados para utilizarse varias veces.'),
  (3, 'Productos desechables', 'Productos destinados a un uso limitado antes de su descarte.');

INSERT INTO pais (id_pais,nombre) VALUES
  (1, 'México');

INSERT INTO material (id_material,nombre,descripcion,tipo,reciclable) VALUES
  (1, 'PET', 'Polietileno tereftalato utilizado en envases.', 'Plástico', TRUE),
  (2, 'Vidrio', 'Material utilizado en envases de bebidas.', 'Vidrio', TRUE),
  (3, 'Aluminio', 'Metal utilizado en envases de bebidas.', 'Metal', TRUE),
  (4, 'Acero inoxidable', 'Aleación metálica utilizada en productos reutilizables.', 'Metal', TRUE);

INSERT INTO fuente (id_fuente,nombre,tipo,url) VALUES
  (1, 'INECC - Estudio de ACV de envases de PET posconsumo en México', 'Estudio institucional', 'https://www.gob.mx/inecc/documentos/estudio-de-analisis-de-ciclo-de-vida-acv-de-envases-de-bebidas-de-polietilen-tereftalato-pet-en-la-fase-de-pos-consumo'),
  (2, 'UANL - Sustentabilidad de materiales para envasado de refrescos', 'Artículo científico', 'https://doi.org/10.29105/ingenierias27.96-947'),
  (3, 'UNAM - Análisis de ciclo de vida de botellas PET recolectadas en Ecatepec', 'Tesis de maestría', 'https://repositorio.unam.mx/contenidos/348001');

INSERT INTO producto (id_producto,nombre,marca,precio_aproximado,vida_util,id_categoria,id_pais,activo) VALUES
  (1, 'Botella PET para refresco de 355 ml', 'Coca-Cola', NULL, NULL, 1, NULL, TRUE),
  (2, 'Envase de vidrio para refresco de 355 ml', 'Coca-Cola', NULL, NULL, 1, NULL, TRUE),
  (3, 'Lata de aluminio para refresco de 355 ml', 'Coca-Cola', NULL, NULL, 1, NULL, TRUE);

INSERT INTO producto_material (id_producto,id_material) VALUES
  (1, 1),
  (2, 2),
  (3, 3);

INSERT INTO impacto_ambiental (id_impacto,id_producto,id_fuente,consumo_agua,consumo_energia,emisiones_co2,residuos_generados,nivel_impacto,fecha_dato) VALUES
  (1, 1, 2, NULL, 1.80, 0.095000, NULL, 'Bajo (caso nacional)', NULL),
  (2, 2, 2, NULL, 7.60, 0.813000, NULL, 'Alto (caso nacional)', NULL),
  (3, 3, 2, NULL, 5.10, 0.301000, NULL, 'Medio (caso nacional)', NULL);
