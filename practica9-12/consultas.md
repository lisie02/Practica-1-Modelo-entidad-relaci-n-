# Parte 3. Consultas en SQL (EcoData)

Cada consulta está en [`consultas/`](consultas/). El contenedor las ejecuta en orden
(`scripts/consultas.sh`) y muestra la pregunta y el resultado. Los resultados de este documento
son los que devolvió la base reconstruida con las migraciones 001 a 021.

Sobre los datos: los 3 envases tienen mediciones reales (UANL). Los 7 productos de la migración 019
**no tienen medición a propósito**, porque no se inventan cifras ambientales. Eso permite mostrar
cómo una reunión interna pierde filas y cómo se comportan los `NULL`. Usuarios, sesiones y
solicitudes son datos de prueba ficticios (migración 016).

| Tema | Consultas |
|---|---|
| Proyección, duplicados y orden | 01, 02 |
| Condiciones | 03, 04, 05 |
| Funciones agregadas | 06, 07 |
| Agrupación | 08, 09, 10 |
| Reunión | 11, 12, 13, 14 |
| Operaciones de conjuntos | 15, 16 |
| Subconsultas en WHERE | 17, 18, 19 |
| Subconsultas en FROM | 20, 21 |
| Subconsultas correlacionadas | 22, 23, 24 |
| Consultas analíticas | 25, 26, 27 |

## Proyección, duplicados y orden

### 01. ¿Qué combinaciones distintas de categoría y tipo de material existen en el catálogo?

Archivo: [`consultas/01-proyeccion-distinct.sql`](consultas/01-proyeccion-distinct.sql)

```sql
SELECT DISTINCT c.nombre AS categoria, m.tipo AS tipo_material
FROM producto p
JOIN categoria c          ON c.id_categoria = p.id_categoria
JOIN producto_material pm ON pm.id_producto = p.id_producto
JOIN material m           ON m.id_material  = pm.id_material
ORDER BY categoria, tipo_material;
```

**Resultado (9 filas):**

```
        categoria        | tipo_material 
-------------------------+---------------
 Envases para bebidas    | Metal
 Envases para bebidas    | Plástico
 Envases para bebidas    | Vidrio
 Productos desechables   | Celulosa
 Productos desechables   | Plástico
 Productos reutilizables | Elastómero
 Productos reutilizables | Metal
 Productos reutilizables | Plástico
 Productos reutilizables | Vidrio
(9 rows)
```

**Por qué es correcto:** Sin `DISTINCT` la reunión da 12 renglones (uno por renglón de `producto_material`). Se repiten «Reutilizables | Metal» (botella de acero y termo), «Reutilizables | Plástico» (polipropileno de la botella de acero y de la bolsa) y «Desechables | Plástico» (vaso PET y vaso de unicel): 12 − 3 = 9. `DISTINCT` compara la pareja completa, no cada columna por separado.

### 02. ¿Cuál es el catálogo de productos ordenado por categoría y, dentro de cada una, por nombre?

Archivo: [`consultas/02-proyeccion-orden.sql`](consultas/02-proyeccion-orden.sql)

```sql
SELECT c.nombre AS categoria, p.nombre AS producto, p.marca
FROM producto p
JOIN categoria c ON c.id_categoria = p.id_categoria
ORDER BY c.nombre ASC, p.nombre ASC;
```

**Resultado (10 filas):**

```
        categoria        |                      producto                      |   marca   
-------------------------+----------------------------------------------------+-----------
 Envases para bebidas    | Botella PET para refresco de 355 ml                | Coca-Cola
 Envases para bebidas    | Envase de vidrio para refresco de 355 ml           | Coca-Cola
 Envases para bebidas    | Lata de aluminio para refresco de 355 ml           | Coca-Cola
 Productos desechables   | Popote de papel                                    | 
 Productos desechables   | Vaso desechable de PET de 500 ml                   | 
 Productos desechables   | Vaso desechable de unicel de 250 ml                | 
 Productos reutilizables | Bolsa reutilizable de polipropileno                | 
 Productos reutilizables | Botella de vidrio retornable de 500 ml             | Coca-Cola
 Productos reutilizables | Botella reutilizable de acero inoxidable de 750 ml | 
 Productos reutilizables | Termo de acero inoxidable de 500 ml                | 
(10 rows)
```

**Por qué es correcto:** Son los 10 productos de `producto`. El segundo criterio (`p.nombre`) solo decide el orden **dentro** de cada categoría; las marcas vacías son `NULL` (7 productos genéricos de la migración 019).

## Condiciones

### 03. ¿Qué productos tienen «acero» en su nombre?

Archivo: [`consultas/03-condicion-like.sql`](consultas/03-condicion-like.sql)

```sql
SELECT nombre
FROM producto
WHERE nombre LIKE '%acero%'
ORDER BY nombre;
```

**Resultado (2 filas):**

```
                       nombre                       
----------------------------------------------------
 Botella reutilizable de acero inoxidable de 750 ml
 Termo de acero inoxidable de 500 ml
(2 rows)
```

**Por qué es correcto:** `LIKE '%acero%'` distingue mayúsculas: encuentra «acero» dentro del nombre en 2 productos. Con `'Acero%'` no encontraría ninguno, porque ningún nombre empieza con esa palabra.

### 04. ¿Qué solicitudes de acceso del primer semestre de 2026 siguen pendientes o fueron rechazadas?

Archivo: [`consultas/04-condicion-between-in.sql`](consultas/04-condicion-between-in.sql)

```sql
SELECT id_solicitud, correo, estado, fecha_solicitud::date AS fecha
FROM solicitud_acceso
WHERE fecha_solicitud BETWEEN TIMESTAMPTZ '2026-01-01 00:00-06' AND TIMESTAMPTZ '2026-06-30 23:59:59-06'
  AND estado IN ('pendiente', 'rechazada')
ORDER BY fecha_solicitud;
```

**Resultado (0 filas):**

```
 id_solicitud | correo | estado | fecha 
--------------+--------+--------+-------
(0 rows)
```

**Por qué es correcto:** De las 10 solicitudes, en el primer semestre de 2026 hay 3 (ids 4, 5 y 6). La 4 está aprobada, así que el `IN` la descarta y quedan las 2 pendientes. `BETWEEN` incluye los dos extremos.

### 05. ¿De qué materiales no se sabe si son reciclables? (comparar = NULL con IS NULL)

Archivo: [`consultas/05-condicion-null.sql`](consultas/05-condicion-null.sql)

```sql
SELECT 'reciclable = NULL'  AS condicion, COUNT(*) AS materiales FROM material WHERE reciclable = NULL
UNION ALL
SELECT 'reciclable IS NULL', COUNT(*) FROM material WHERE reciclable IS NULL
UNION ALL
SELECT 'reciclable IS NOT TRUE', COUNT(*) FROM material WHERE reciclable IS NOT TRUE;

SELECT nombre, tipo, reciclable
FROM material
WHERE reciclable IS NULL;
```

**Resultado (3 y 1 filas):**

```
       condicion        | materiales 
------------------------+------------
 reciclable = NULL      |          0
 reciclable IS NULL     |          1
 reciclable IS NOT TRUE |          2
(3 rows)

 nombre  |    tipo    | reciclable 
---------+------------+------------
 Silicón | Elastómero | 
(1 row)
```

**Por qué es correcto:** `reciclable = NULL` da 0 porque comparar con `NULL` da *desconocido*, nunca verdadero. `IS NULL` encuentra el silicón. `IS NOT TRUE` cuenta 2: el silicón (NULL) y el unicel (FALSE).

## Funciones agregadas

### 06. ¿Cuántos productos hay, cuántos tienen marca, cuántos precio, y cuántas marcas distintas?

Archivo: [`consultas/06-agregadas-count.sql`](consultas/06-agregadas-count.sql)

```sql
SELECT COUNT(*)                  AS productos,
       COUNT(marca)              AS con_marca,
       COUNT(DISTINCT marca)     AS marcas_distintas,
       COUNT(precio_aproximado)  AS con_precio,
       MIN(precio_aproximado)    AS precio_minimo,
       MAX(precio_aproximado)    AS precio_maximo
FROM producto;
```

**Resultado (1 fila):**

```
 productos | con_marca | marcas_distintas | con_precio | precio_minimo | precio_maximo 
-----------+-----------+------------------+------------+---------------+---------------
        10 |         4 |                1 |          0 |               |              
(1 row)
```

**Por qué es correcto:** `COUNT(*)` cuenta 10 renglones. `COUNT(marca)` ignora los 6 `NULL` y da 4 (tres envases y la botella retornable, todos Coca-Cola), por eso `COUNT(DISTINCT marca)` = 1. Ningún producto tiene precio: `COUNT` da 0 y `MIN`/`MAX` devuelven `NULL`, no 0.

### 07. ¿Cuál es el CO2 mínimo, máximo, total y promedio por producto, y cómo cambia el promedio si los productos sin medición cuentan como 0?

Archivo: [`consultas/07-agregadas-nulos.sql`](consultas/07-agregadas-nulos.sql)

```sql
SELECT COUNT(*)                          AS productos,
       COUNT(i.emisiones_co2)            AS con_medicion,
       MIN(i.emisiones_co2)              AS minimo,
       MAX(i.emisiones_co2)              AS maximo,
       SUM(i.emisiones_co2)              AS total,
       ROUND(AVG(i.emisiones_co2), 4)    AS promedio_ignora_nulos,
       ROUND(AVG(COALESCE(i.emisiones_co2, 0)), 4) AS promedio_nulos_como_cero
FROM producto p
LEFT JOIN impacto_ambiental i ON i.id_producto = p.id_producto;
```

**Resultado (1 fila):**

```
 productos | con_medicion |  minimo  |  maximo  |  total   | promedio_ignora_nulos | promedio_nulos_como_cero 
-----------+--------------+----------+----------+----------+-----------------------+--------------------------
        10 |            3 | 0.095000 | 0.813000 | 1.209000 |                0.4030 |                   0.1209
(1 row)
```

**Por qué es correcto:** Mediciones: 0.095, 0.813 y 0.301; total 1.209. `AVG` ignora los 7 `NULL` y divide entre 3 (0.4030). Con `COALESCE(…, 0)` divide entre 10 (0.1209). La segunda cifra es engañosa: trata la falta de medición como «cero emisiones».

## Agrupación

### 08. ¿Qué categorías tienen más de 3 productos?

Archivo: [`consultas/08-agrupacion-having.sql`](consultas/08-agrupacion-having.sql)

```sql
SELECT c.nombre AS categoria, COUNT(*) AS productos
FROM producto p
JOIN categoria c ON c.id_categoria = p.id_categoria
GROUP BY c.nombre
HAVING COUNT(*) > 3
ORDER BY productos DESC;
```

**Resultado (1 fila):**

```
        categoria        | productos 
-------------------------+-----------
 Productos reutilizables |         4
(1 row)
```

**Por qué es correcto:** Conteo a mano: envases 3, desechables 3, reutilizables 4. Solo reutilizables cumple `> 3`. `HAVING` se evalúa después de agrupar; un `WHERE COUNT(*) > 3` no es válido porque `WHERE` actúa antes, renglón por renglón.

### 09. ¿Qué materiales se usan en más de un producto?

Archivo: [`consultas/09-agrupacion-materiales.sql`](consultas/09-agrupacion-materiales.sql)

```sql
SELECT m.nombre AS material, COUNT(*) AS productos
FROM producto_material pm
JOIN material m ON m.id_material = pm.id_material
GROUP BY m.nombre
HAVING COUNT(*) > 1
ORDER BY productos DESC, material;
```

**Resultado (4 filas):**

```
     material     | productos 
------------------+-----------
 Acero inoxidable |         2
 PET              |         2
 Polipropileno    |         2
 Vidrio           |         2
(4 rows)
```

**Por qué es correcto:** En `producto_material` (12 renglones) se repiten acero inoxidable, PET, polipropileno y vidrio, 2 veces cada uno. Los otros 4 materiales aparecen una vez (aluminio, poliestireno, papel, silicón) o ninguna.

### 10. Entre las solicitudes presentadas en 2026, ¿qué estados tienen al menos 2? (WHERE filtra renglones, HAVING filtra grupos)

Archivo: [`consultas/10-agrupacion-where-vs-having.sql`](consultas/10-agrupacion-where-vs-having.sql)

```sql
SELECT estado, COUNT(*) AS solicitudes
FROM solicitud_acceso
WHERE fecha_solicitud >= TIMESTAMPTZ '2026-01-01 00:00-06'
GROUP BY estado
HAVING COUNT(*) >= 2
ORDER BY estado;
```

**Resultado (1 fila):**

```
  estado   | solicitudes 
-----------+-------------
 pendiente |           2
(1 row)
```

**Por qué es correcto:** `WHERE` deja 7 solicitudes de 2026: 2 aprobadas, 4 pendientes y 1 rechazada. `HAVING` elimina el grupo «rechazada» (1). Si la condición de fecha estuviera en `HAVING`, no se podría escribir, porque `fecha_solicitud` no está agrupada.

## Reunión

### 11. ¿Qué productos tienen impacto medido y cuánto CO2 emiten? (reunión interna)

Archivo: [`consultas/11-reunion-interna.sql`](consultas/11-reunion-interna.sql)

```sql
SELECT p.nombre AS producto, i.emisiones_co2, i.nivel_impacto
FROM producto p
INNER JOIN impacto_ambiental i ON i.id_producto = p.id_producto
ORDER BY i.emisiones_co2;
```

**Resultado (3 filas):**

```
                 producto                 | emisiones_co2 |     nivel_impacto     
------------------------------------------+---------------+-----------------------
 Botella PET para refresco de 355 ml      |      0.095000 | Bajo (caso nacional)
 Lata de aluminio para refresco de 355 ml |      0.301000 | Medio (caso nacional)
 Envase de vidrio para refresco de 355 ml |      0.813000 | Alto (caso nacional)
(3 rows)
```

**Por qué es correcto:** Son los 3 renglones de `impacto_ambiental`. **Esta reunión interna pierde 7 productos**: los que no tienen medición (consulta 12).

### 12. ¿Cuál es el CO2 de cada producto del catálogo, incluyendo los que aún no tienen medición? (reunión externa)

Archivo: [`consultas/12-reunion-externa.sql`](consultas/12-reunion-externa.sql)

```sql
SELECT p.nombre AS producto,
       COALESCE(i.emisiones_co2::text, 'sin medición') AS emisiones_co2
FROM producto p
LEFT JOIN impacto_ambiental i ON i.id_producto = p.id_producto
ORDER BY i.emisiones_co2 NULLS LAST, p.nombre;
```

**Resultado (10 filas):**

```
                      producto                      | emisiones_co2 
----------------------------------------------------+---------------
 Botella PET para refresco de 355 ml                | 0.095000
 Lata de aluminio para refresco de 355 ml           | 0.301000
 Envase de vidrio para refresco de 355 ml           | 0.813000
 Bolsa reutilizable de polipropileno                | sin medición
 Botella de vidrio retornable de 500 ml             | sin medición
 Botella reutilizable de acero inoxidable de 750 ml | sin medición
 Popote de papel                                    | sin medición
 Termo de acero inoxidable de 500 ml                | sin medición
 Vaso desechable de PET de 500 ml                   | sin medición
 Vaso desechable de unicel de 250 ml                | sin medición
(10 rows)
```

**Por qué es correcto:** Devuelve los 10 productos: 3 con medición y 7 con `NULL`, mostrado como «sin medición». La reunión interna de la consulta 11 pierde esos 7. Comprobación: 10 = 3 + 7 (consulta 23).

### 13. ¿Qué pares de productos comparten al menos un material? (reunión de una tabla consigo misma)

Archivo: [`consultas/13-reunion-misma-tabla.sql`](consultas/13-reunion-misma-tabla.sql)

```sql
SELECT p1.nombre AS producto_1, p2.nombre AS producto_2, m.nombre AS material_compartido
FROM producto_material a
JOIN producto_material b ON b.id_material = a.id_material
                        AND a.id_producto < b.id_producto
JOIN producto p1 ON p1.id_producto = a.id_producto
JOIN producto p2 ON p2.id_producto = b.id_producto
JOIN material m  ON m.id_material  = a.id_material
ORDER BY material_compartido, producto_1;
```

**Resultado (4 filas):**

```
                producto_1                |                     producto_2                     | material_compartido 
------------------------------------------+----------------------------------------------------+---------------------
 Termo de acero inoxidable de 500 ml      | Botella reutilizable de acero inoxidable de 750 ml | Acero inoxidable
 Botella PET para refresco de 355 ml      | Vaso desechable de PET de 500 ml                   | PET
 Bolsa reutilizable de polipropileno      | Botella reutilizable de acero inoxidable de 750 ml | Polipropileno
 Envase de vidrio para refresco de 355 ml | Botella de vidrio retornable de 500 ml             | Vidrio
(4 rows)
```

**Por qué es correcto:** Se usa `producto_material` dos veces con alias `a` y `b`. `a.id_producto < b.id_producto` evita el par de un producto consigo mismo y el mismo par al revés. Son 4 pares, uno por cada material repetido de la consulta 9.

### 14. ¿Qué productos desechables contienen un material que no es reciclable o cuya reciclabilidad se desconoce? (cuatro tablas)

Archivo: [`consultas/14-reunion-tres-tablas.sql`](consultas/14-reunion-tres-tablas.sql)

```sql
SELECT p.nombre AS producto, m.nombre AS material, m.reciclable
FROM producto p
JOIN categoria c          ON c.id_categoria = p.id_categoria
JOIN producto_material pm ON pm.id_producto = p.id_producto
JOIN material m           ON m.id_material  = pm.id_material
WHERE c.nombre = 'Productos desechables'
  AND m.reciclable IS NOT TRUE
ORDER BY p.nombre;
```

**Resultado (1 fila):**

```
              producto               |        material        | reciclable 
-------------------------------------+------------------------+------------
 Vaso desechable de unicel de 250 ml | Poliestireno expandido | f
(1 row)
```

**Por qué es correcto:** Reúne `producto`, `categoria`, `producto_material` y `material`. De los 3 desechables (popote: papel; vaso PET: PET; vaso unicel: poliestireno), solo el unicel tiene un material con `reciclable` distinto de verdadero.

## Operaciones de conjuntos

### 15. ¿Cuántas personas distintas han tenido contacto con EcoData, ya sea como usuarios o como solicitantes? (UNION)

Archivo: [`consultas/15-conjuntos-union.sql`](consultas/15-conjuntos-union.sql)

```sql
SELECT COUNT(*) AS personas_distintas
FROM (SELECT LOWER(correo) AS correo FROM usuario_ecodata
      UNION
      SELECT LOWER(correo) FROM solicitud_acceso) t;

SELECT (SELECT COUNT(*) FROM usuario_ecodata)  AS usuarios,
       (SELECT COUNT(*) FROM solicitud_acceso) AS solicitudes;
```

**Resultado (1 y 1 filas):**

```
 personas_distintas 
--------------------
                  8
(1 row)

 usuarios | solicitudes 
----------+-------------
        5 |           4
(1 row)
```

**Por qué es correcto:** Hay 5 usuarios y 10 solicitudes. 4 solicitantes ya son usuarios (capturistas 1 a 4) y la administradora nunca hizo solicitud: 5 + 10 − 4 = 11. `UNION` elimina los 4 correos repetidos; `UNION ALL` daría 15.

### 16. ¿Qué solicitantes todavía no tienen cuenta de usuario? (EXCEPT)

Archivo: [`consultas/16-conjuntos-except.sql`](consultas/16-conjuntos-except.sql)

```sql
SELECT LOWER(correo) AS correo FROM solicitud_acceso
EXCEPT
SELECT LOWER(correo) FROM usuario_ecodata
ORDER BY correo;
```

**Resultado (3 filas):**

```
         correo         
------------------------
 pendiente3@ejemplo.com
 pendiente4@ejemplo.com
 rechazada2@ejemplo.com
(3 rows)
```

**Por qué es correcto:** Son los 10 correos de solicitudes menos los 4 que también están en `usuario_ecodata`: quedan 6. Se usa `LOWER` en ambos lados porque la base considera iguales los correos sin importar mayúsculas (índice `uq_usuario_ecodata_correo`).

## Subconsultas en WHERE

### 17. ¿Qué productos emiten más CO2 que el promedio de los productos medidos? (subconsulta de una sola fila)

Archivo: [`consultas/17-subconsulta-una-fila.sql`](consultas/17-subconsulta-una-fila.sql)

```sql
SELECT p.nombre, i.emisiones_co2,
       (SELECT ROUND(AVG(emisiones_co2), 6) FROM impacto_ambiental) AS promedio
FROM producto p
JOIN impacto_ambiental i ON i.id_producto = p.id_producto
WHERE i.emisiones_co2 > (SELECT AVG(emisiones_co2) FROM impacto_ambiental);
```

**Resultado (1 fila):**

```
                  nombre                  | emisiones_co2 | promedio 
------------------------------------------+---------------+----------
 Envase de vidrio para refresco de 355 ml |      0.813000 | 0.403000
(1 row)
```

**Por qué es correcto:** La subconsulta devuelve una sola fila, el promedio 0.403. Solo el vidrio (0.813) lo supera; el aluminio (0.301) y el PET (0.095) quedan debajo.

### 18. ¿Qué productos contienen algún material no reciclable o de reciclabilidad desconocida? (IN con varias filas)

Archivo: [`consultas/18-subconsulta-in.sql`](consultas/18-subconsulta-in.sql)

```sql
SELECT nombre
FROM producto
WHERE id_producto IN (SELECT pm.id_producto
                      FROM producto_material pm
                      JOIN material m ON m.id_material = pm.id_material
                      WHERE m.reciclable IS NOT TRUE)
ORDER BY nombre;
```

**Resultado (2 filas):**

```
               nombre                
-------------------------------------
 Termo de acero inoxidable de 500 ml
 Vaso desechable de unicel de 250 ml
(2 rows)
```

**Por qué es correcto:** La subconsulta devuelve varias filas: los productos con un material cuyo `reciclable` no es verdadero (termo por el silicón y vaso de unicel). Se usa `IS NOT TRUE` porque `= FALSE` no encontraría el silicón (`NULL`).

### 19. ¿Qué producto medido consume más energía que todos los demás? (>= ALL)

Archivo: [`consultas/19-subconsulta-all.sql`](consultas/19-subconsulta-all.sql)

```sql
SELECT p.nombre, i.consumo_energia
FROM producto p
JOIN impacto_ambiental i ON i.id_producto = p.id_producto
WHERE i.consumo_energia >= ALL (SELECT consumo_energia
                                FROM impacto_ambiental
                                WHERE consumo_energia IS NOT NULL);
```

**Resultado (1 fila):**

```
                  nombre                  | consumo_energia 
------------------------------------------+-----------------
 Envase de vidrio para refresco de 355 ml |            7.60
(1 row)
```

**Por qué es correcto:** `>= ALL` compara contra las 3 energías (1.80, 7.60 y 5.10): solo 7.60 es mayor o igual que todas. Se filtran los `NULL` en la subconsulta porque un solo `NULL` haría que `>= ALL` diera *desconocido* para todos y la consulta devolvería 0 filas.

## Subconsultas en FROM

### 20. ¿Cuántos materiales tiene en promedio un producto de cada categoría? (promedio de un conteo)

Archivo: [`consultas/20-subconsulta-from-promedio.sql`](consultas/20-subconsulta-from-promedio.sql)

```sql
SELECT categoria,
       COUNT(*)                     AS productos,
       ROUND(AVG(materiales), 2)    AS materiales_promedio,
       MAX(materiales)              AS materiales_maximo
FROM (SELECT c.nombre AS categoria, p.id_producto, COUNT(pm.id_material) AS materiales
      FROM producto p
      JOIN categoria c ON c.id_categoria = p.id_categoria
      LEFT JOIN producto_material pm ON pm.id_producto = p.id_producto
      GROUP BY c.nombre, p.id_producto) AS por_producto
GROUP BY categoria
ORDER BY categoria;
```

**Resultado (3 filas):**

```
        categoria        | productos | materiales_promedio | materiales_maximo 
-------------------------+-----------+---------------------+-------------------
 Envases para bebidas    |         3 |                1.00 |                 1
 Productos desechables   |         3 |                1.00 |                 1
 Productos reutilizables |         4 |                1.50 |                 2
(3 rows)
```

**Por qué es correcto:** La tabla derivada cuenta los materiales de cada producto; la consulta externa promedia esos conteos. Con una sola consulta no se puede, porque no se pueden anidar agregados (`AVG(COUNT(...))`). Reutilizables: (2 + 2 + 1 + 1) / 4 = 1.50.

### 21. En cada categoría, ¿qué producto(s) usan más materiales? (con empates)

Archivo: [`consultas/21-subconsulta-from-maximo.sql`](consultas/21-subconsulta-from-maximo.sql)

```sql
SELECT t.categoria, t.producto, t.materiales
FROM (SELECT c.nombre AS categoria, p.nombre AS producto, COUNT(*) AS materiales
      FROM producto p
      JOIN categoria c          ON c.id_categoria = p.id_categoria
      JOIN producto_material pm ON pm.id_producto = p.id_producto
      GROUP BY c.nombre, p.nombre) AS t
JOIN (SELECT categoria, MAX(materiales) AS maximo
      FROM (SELECT c.nombre AS categoria, p.id_producto, COUNT(*) AS materiales
            FROM producto p
            JOIN categoria c          ON c.id_categoria = p.id_categoria
            JOIN producto_material pm ON pm.id_producto = p.id_producto
            GROUP BY c.nombre, p.id_producto) AS x
      GROUP BY categoria) AS mx
  ON mx.categoria = t.categoria AND t.materiales = mx.maximo
ORDER BY t.categoria, t.producto;
```

**Resultado (8 filas):**

```
        categoria        |                      producto                      | materiales 
-------------------------+----------------------------------------------------+------------
 Envases para bebidas    | Botella PET para refresco de 355 ml                |          1
 Envases para bebidas    | Envase de vidrio para refresco de 355 ml           |          1
 Envases para bebidas    | Lata de aluminio para refresco de 355 ml           |          1
 Productos desechables   | Popote de papel                                    |          1
 Productos desechables   | Vaso desechable de PET de 500 ml                   |          1
 Productos desechables   | Vaso desechable de unicel de 250 ml                |          1
 Productos reutilizables | Botella reutilizable de acero inoxidable de 750 ml |          2
 Productos reutilizables | Termo de acero inoxidable de 500 ml                |          2
(8 rows)
```

**Por qué es correcto:** El máximo por categoría se calcula en otra tabla derivada y se reúne con los conteos, así que **conserva los empates**: en envases y desechables todos empatan con 1 material; en reutilizables empatan la botella de acero y el termo con 2. Con `ORDER BY … LIMIT 1` se perderían.

## Subconsultas correlacionadas

### 22. ¿Qué usuarios tenían al menos una sesión vigente el 10 de diciembre de 2026 a mediodía? (EXISTS)

Archivo: [`consultas/22-correlacionada-exists.sql`](consultas/22-correlacionada-exists.sql)

```sql
SELECT u.nombre, u.rol
FROM usuario_ecodata u
WHERE EXISTS (SELECT 1
              FROM usuario_sesion_ecodata s
              WHERE s.id_usuario = u.id_usuario
                AND TIMESTAMPTZ '2026-12-10 12:00-06' BETWEEN s.creada_en AND s.expira_en)
ORDER BY u.nombre;
```

**Resultado (2 filas):**

```
         nombre         |    rol     
------------------------+------------
 Administradora EcoData | admin
 Capturista Dos         | capturista
(2 rows)
```

**Por qué es correcto:** Sesiones (de 7 días): la administradora tiene una del 28/11 (vencida el 05/12) y otra del 08/12 (vigente hasta el 15/12); la capturista Dos, una del 05/12 (vigente hasta el 12/12). Las de capturista Uno (marzo) y Tres (julio) ya vencieron. La subconsulta usa `u.id_usuario` de la consulta externa: es correlacionada.

### 23. ¿Qué productos del catálogo no tienen ninguna medición de impacto? (NOT EXISTS)

Archivo: [`consultas/23-correlacionada-not-exists.sql`](consultas/23-correlacionada-not-exists.sql)

```sql
SELECT p.nombre
FROM producto p
WHERE NOT EXISTS (SELECT 1
                  FROM impacto_ambiental i
                  WHERE i.id_producto = p.id_producto)
ORDER BY p.nombre;
```

**Resultado (7 filas):**

```
                       nombre                       
----------------------------------------------------
 Bolsa reutilizable de polipropileno
 Botella de vidrio retornable de 500 ml
 Botella reutilizable de acero inoxidable de 750 ml
 Popote de papel
 Termo de acero inoxidable de 500 ml
 Vaso desechable de PET de 500 ml
 Vaso desechable de unicel de 250 ml
(7 rows)
```

**Por qué es correcto:** Son los 7 productos de la migración 019, que a propósito no tienen mediciones. Coincide con los 7 `NULL` de la consulta 12.

### 24. ¿En qué categorías TODOS los productos están hechos solo de materiales reciclables? (NOT EXISTS doble)

Archivo: [`consultas/24-correlacionada-todos.sql`](consultas/24-correlacionada-todos.sql)

```sql
SELECT c.nombre AS categoria
FROM categoria c
WHERE EXISTS (SELECT 1 FROM producto p WHERE p.id_categoria = c.id_categoria)
  AND NOT EXISTS (
        SELECT 1
        FROM producto p
        WHERE p.id_categoria = c.id_categoria
          AND EXISTS (SELECT 1
                      FROM producto_material pm
                      JOIN material m ON m.id_material = pm.id_material
                      WHERE pm.id_producto = p.id_producto
                        AND m.reciclable IS NOT TRUE))
ORDER BY c.nombre;
```

**Resultado (1 fila):**

```
      categoria       
----------------------
 Envases para bebidas
(1 row)
```

**Por qué es correcto:** Pregunta con «todos»: una categoría cumple si **no existe** un producto suyo que tenga un material no reciclable. Envases: PET, vidrio y aluminio son reciclables, así que cumple. Desechables: el unicel no lo es. Reutilizables: el termo tiene silicón de reciclabilidad desconocida. El primer `EXISTS` evita que una categoría sin productos cumpla «por vacío».

## Consultas analíticas

### 25. ¿Qué fracción de los productos de cada tipo de material tiene ya una medición de impacto? (expresión WITH)

Archivo: [`consultas/25-analitica-with.sql`](consultas/25-analitica-with.sql)

```sql
WITH producto_tipo AS (
    SELECT DISTINCT m.tipo, p.id_producto
    FROM producto p
    JOIN producto_material pm ON pm.id_producto = p.id_producto
    JOIN material m           ON m.id_material  = pm.id_material
),
medidos AS (
    SELECT DISTINCT id_producto FROM impacto_ambiental
)
SELECT pt.tipo,
       COUNT(*)                       AS productos,
       COUNT(md.id_producto)          AS con_medicion,
       ROUND(100.0 * COUNT(md.id_producto) / COUNT(*), 1) AS porcentaje_medido
FROM producto_tipo pt
LEFT JOIN medidos md ON md.id_producto = pt.id_producto
GROUP BY pt.tipo
ORDER BY porcentaje_medido DESC, pt.tipo;
```

**Resultado (5 filas):**

```
    tipo    | productos | con_medicion | porcentaje_medido 
------------+-----------+--------------+-------------------
 Vidrio     |         2 |            1 |              50.0
 Metal      |         3 |            1 |              33.3
 Plástico   |         5 |            1 |              20.0
 Celulosa   |         1 |            0 |               0.0
 Elastómero |         1 |            0 |               0.0
(5 rows)
```

**Por qué es correcto:** El `WITH` define dos tablas temporales con nombre (`producto_tipo` y `medidos`) que se leen como si fueran tablas. Vidrio: 2 productos (envase y retornable), 1 medido = 50 %. Plástico: 5 productos, solo la botella PET medida = 20 %.

### 26. ¿Cómo se clasifican los productos medidos por CO2 y qué porcentaje del total aporta cada uno? (RANK y SUM OVER)

Archivo: [`consultas/26-ventana-ranking.sql`](consultas/26-ventana-ranking.sql)

```sql
SELECT p.nombre,
       i.emisiones_co2,
       RANK() OVER (ORDER BY i.emisiones_co2 DESC)                       AS lugar,
       ROUND(100 * i.emisiones_co2 / SUM(i.emisiones_co2) OVER (), 1)    AS porcentaje_del_total
FROM producto p
JOIN impacto_ambiental i ON i.id_producto = p.id_producto
ORDER BY lugar;
```

**Resultado (3 filas):**

```
                  nombre                  | emisiones_co2 | lugar | porcentaje_del_total 
------------------------------------------+---------------+-------+----------------------
 Envase de vidrio para refresco de 355 ml |      0.813000 |     1 |                 67.2
 Lata de aluminio para refresco de 355 ml |      0.301000 |     2 |                 24.9
 Botella PET para refresco de 355 ml      |      0.095000 |     3 |                  7.9
(3 rows)
```

**Por qué es correcto:** `RANK()` numera por emisiones sin colapsar renglones como haría `GROUP BY`. `SUM(...) OVER ()` es el total 1.209 en cada renglón: 0.813 / 1.209 = 67.2 %. Si dos productos empataran, `RANK` les daría el mismo lugar.

### 27. ¿Cuántas solicitudes de acceso llegaron cada trimestre, cuántas van acumuladas y cuánto cambió respecto al trimestre anterior? (SUM OVER y LAG)

Archivo: [`consultas/27-ventana-acumulado.sql`](consultas/27-ventana-acumulado.sql)

```sql
SELECT trimestre,
       solicitudes,
       SUM(solicitudes) OVER (ORDER BY trimestre)            AS acumuladas,
       solicitudes - LAG(solicitudes) OVER (ORDER BY trimestre) AS cambio
FROM (SELECT to_char(fecha_solicitud AT TIME ZONE 'America/Mexico_City', 'YYYY-"T"Q') AS trimestre,
             COUNT(*) AS solicitudes
      FROM solicitud_acceso
      GROUP BY 1) t
ORDER BY trimestre;
```

**Resultado (1 fila):**

```
 trimestre | solicitudes | acumuladas | cambio 
-----------+-------------+------------+--------
 2026-T4   |           4 |          4 |       
(1 row)
```

**Por qué es correcto:** Trimestres (hora de Ciudad de México): 2025-T4 tiene 3 (oct, nov y dic); 2026-T1, 2 (ene y feb); 2026-T2, 1 (abr); 2026-T4, 4. `SUM OVER` acumula 3, 5, 6 y 10 (el total). `LAG` da `NULL` en el primer trimestre porque no hay uno anterior. 2026-T3 no aparece porque no tuvo solicitudes.

