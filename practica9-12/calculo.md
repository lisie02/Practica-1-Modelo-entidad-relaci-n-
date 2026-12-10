# Parte 1. Cálculo relacional (EcoData)

Base: `ecodata`, reconstruida con `scripts/reconstruir.sh` (migraciones 001 a 015).
Grupo de RelaX: [`calculo/relax-ecodata.txt`](calculo/relax-ecodata.txt), generado
a partir de esa misma base para que RelaX y PostgreSQL trabajen con los mismos datos.
Se carga en RelaX desde *Group Editor* y las consultas se ejecutan en la pestaña **TRC**.

> RelaX no acepta `forall`, así que ∀ se escribe como ¬∃…¬ («no existe uno que no»).

**Variables seguras.** En las cinco expresiones, cada variable aparece primero atada
a su relación (`material(m)`, `producto(p)`, `impacto_ambiental(i)`, …). Ninguna
expresión deja una variable libre como `{ t | t.tipo = 'Metal' }`, que no sería segura
porque no dice de qué relación sale `t`.

## Ejercicio 1.1. Cinco consultas en cálculo de tuplas

### C1. ¿Qué materiales del catálogo son de tipo metal?

Notación: { m.nombre | material(m) ∧ m.tipo = 'Metal' }

RelaX (TRC):
```
{ m.nombre | material(m) and m.tipo = 'Metal' }
```

SQL equivalente ([`calculo/c1-materiales-metal.sql`](calculo/c1-materiales-metal.sql)):
```sql
SELECT m.nombre
FROM material m
WHERE m.tipo = 'Metal'
ORDER BY m.nombre;
```

Resultado en PostgreSQL (2 filas): `Acero inoxidable`, `Aluminio`.

Captura de RelaX: ![C1 en RelaX](evidencias/calculo/c1-relax.png)

**Comprobación:** RelaX devuelve las mismas 2 filas. A mano: en `material`, solo los
registros 3 y 4 tienen `tipo = 'Metal'`.

---

### C2. ¿Qué productos tienen al menos un registro de impacto con más de 0.3 kg de CO₂? (∃ → EXISTS)

Notación: { p.nombre | producto(p) ∧ ∃i ( impacto_ambiental(i) ∧ i.id_producto = p.id_producto ∧ i.emisiones_co2 > 0.3 ) }

RelaX (TRC):
```
{ p.nombre | producto(p) and exists i (impacto_ambiental(i)
  and i.id_producto = p.id_producto and i.emisiones_co2 > 0.3) }
```

SQL equivalente ([`calculo/c2-existe-emisiones.sql`](calculo/c2-existe-emisiones.sql)):
```sql
SELECT p.nombre
FROM producto p
WHERE EXISTS (SELECT 1
              FROM impacto_ambiental i
              WHERE i.id_producto = p.id_producto
                AND i.emisiones_co2 > 0.3)
ORDER BY p.nombre;
```

Resultado en PostgreSQL (2 filas): `Envase de vidrio para refresco de 355 ml`,
`Lata de aluminio para refresco de 355 ml`.

Captura de RelaX: ![C2 en RelaX](evidencias/calculo/c2-relax.png)

**Comprobación:** RelaX devuelve las mismas 2 filas. A mano: las emisiones son 0.095
(PET), 0.813 (vidrio) y 0.301 (aluminio); solo las dos últimas superan 0.3.
**Traducción:** el cuantificador ∃i se convierte en `EXISTS (subconsulta sobre i)`, y las
condiciones dentro del paréntesis pasan al `WHERE` de la subconsulta.

---

### C3. ¿Qué fuentes reportan el impacto de algún producto hecho de vidrio? (∃ anidado)

Notación: { f.nombre | fuente(f) ∧ ∃i ( impacto_ambiental(i) ∧ i.id_fuente = f.id_fuente ∧
∃pm ( producto_material(pm) ∧ pm.id_producto = i.id_producto ∧
∃m ( material(m) ∧ m.id_material = pm.id_material ∧ m.nombre = 'Vidrio' ) ) ) }

RelaX (TRC):
```
{ f.nombre | fuente(f) and exists i (impacto_ambiental(i)
  and i.id_fuente = f.id_fuente
  and exists pm (producto_material(pm) and pm.id_producto = i.id_producto
  and exists m (material(m) and m.id_material = pm.id_material
  and m.nombre = 'Vidrio'))) }
```

SQL equivalente ([`calculo/c3-fuentes-vidrio.sql`](calculo/c3-fuentes-vidrio.sql)):
```sql
SELECT f.nombre
FROM fuente f
WHERE EXISTS (SELECT 1
              FROM impacto_ambiental i
              WHERE i.id_fuente = f.id_fuente
                AND EXISTS (SELECT 1
                            FROM producto_material pm
                            JOIN material m ON m.id_material = pm.id_material
                            WHERE pm.id_producto = i.id_producto
                              AND m.nombre = 'Vidrio'))
ORDER BY f.nombre;
```

Resultado en PostgreSQL (1 fila): `UANL - Sustentabilidad de materiales para envasado de refrescos`.

Captura de RelaX: ![C3 en RelaX](evidencias/calculo/c3-relax.png)
![C3 en RelaX, continuación](evidencias/calculo/c3.1-relax.png)

**Comprobación:** RelaX devuelve la misma fila. A mano: el vidrio (material 2) solo está
en el producto 2, y el único impacto del producto 2 (id_impacto 2) viene de la fuente 2 (UANL).
En el SQL, los dos últimos ∃ se juntaron en un `JOIN` dentro del mismo `EXISTS`, lo cual es
equivalente.

---

### C4. ¿Qué fuentes reportan el impacto de TODOS los envases para bebidas? (∀ → NOT EXISTS)

Pregunta con «todos»: una fuente cumple si **no existe** un envase del que la fuente
**no** tenga registro de impacto.

Notación con ∀: { f.nombre | fuente(f) ∧ ∀p ( ( producto(p) ∧ ∃c ( categoria(c) ∧ c.id_categoria = p.id_categoria ∧ c.nombre = 'Envases para bebidas' ) ) →
∃i ( impacto_ambiental(i) ∧ i.id_fuente = f.id_fuente ∧ i.id_producto = p.id_producto ) ) }

Equivalencia usada: ∀p (A → B) ≡ ¬∃p (A ∧ ¬B)

Notación como ¬∃…¬: { f.nombre | fuente(f) ∧ ¬∃p ( producto(p) ∧ ∃c ( categoria(c) ∧ c.id_categoria = p.id_categoria ∧ c.nombre = 'Envases para bebidas' ) ∧
¬∃i ( impacto_ambiental(i) ∧ i.id_fuente = f.id_fuente ∧ i.id_producto = p.id_producto ) ) }

RelaX (TRC):
```
{ f.nombre | fuente(f) and not exists p (producto(p)
  and exists c (categoria(c) and c.id_categoria = p.id_categoria
  and c.nombre = 'Envases para bebidas')
  and not exists i (impacto_ambiental(i) and i.id_fuente = f.id_fuente
  and i.id_producto = p.id_producto)) }
```

SQL equivalente ([`calculo/c4-fuentes-todos-envases.sql`](calculo/c4-fuentes-todos-envases.sql)):
```sql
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
```

Resultado en PostgreSQL (1 fila): `UANL - Sustentabilidad de materiales para envasado de refrescos`.

Captura de RelaX: ![C4 en RelaX](evidencias/calculo/c4-relax.png)

**Comprobación:** RelaX devuelve la misma fila. A mano: hay 3 envases (productos 1, 2 y 3).
La UANL (fuente 2) tiene impactos de los tres. El INECC (1) y la UNAM (3) no tienen ningún
registro en `impacto_ambiental`, así que para ellas sí existe un envase sin impacto y quedan
fuera.

---

### C5. ¿Qué materiales del catálogo no se usan en ningún producto? (¬∃ → NOT EXISTS)

Notación: { m.nombre | material(m) ∧ ¬∃pm ( producto_material(pm) ∧ pm.id_material = m.id_material ) }

RelaX (TRC):
```
{ m.nombre | material(m) and not exists pm (producto_material(pm)
  and pm.id_material = m.id_material) }
```

SQL equivalente ([`calculo/c5-materiales-sin-uso.sql`](calculo/c5-materiales-sin-uso.sql)):
```sql
SELECT m.nombre
FROM material m
WHERE NOT EXISTS (SELECT 1
                  FROM producto_material pm
                  WHERE pm.id_material = m.id_material)
ORDER BY m.nombre;
```

Resultado en PostgreSQL (1 fila): `Acero inoxidable`.

Captura de RelaX: ![C5 en RelaX](evidencias/calculo/c5-relax.png)

**Comprobación:** RelaX devuelve la misma fila. A mano: `producto_material` usa los
materiales 1, 2 y 3; el 4 (Acero inoxidable) no aparece.

## Ejercicio 1.2. Cálculo de dominios

Se reescribe **C2** («¿qué productos tienen al menos un registro de impacto con más de
0.3 kg de CO₂?»). RelaX no tiene pestaña de cálculo de dominios, así que esta parte
se entrega escrita y razonada.

En cálculo de dominios cada variable representa **un valor de una columna**, no un renglón
completo. Por eso cada relación se escribe con **una variable por atributo**, en el orden
del esquema real de la base:

- `producto(id_producto, nombre, marca, precio_aproximado, vida_util, id_categoria, id_pais, activo)`
- `impacto_ambiental(id_impacto, id_producto, id_fuente, consumo_agua, consumo_energia, emisiones_co2, residuos_generados, nivel_impacto, fecha_dato)`

### Expresión

{ ⟨n⟩ | ∃ip ∃ma ∃pr ∃vu ∃ic ∃pa ∃ac ( producto(ip, n, ma, pr, vu, ic, pa, ac) ∧
∃ii ∃if ∃ag ∃en ∃e ∃re ∃ni ∃fd ( impacto_ambiental(ii, ip, if, ag, en, e, re, ni, fd) ∧ e > 0.3 ) ) }

- `n` es la única variable **libre**: es el nombre del producto, lo que se devuelve.
- `ip` aparece en **las dos** relaciones. Repetir la misma variable es lo que expresa la
  reunión `i.id_producto = p.id_producto`; en dominios no hace falta escribir esa igualdad.
- `e` toma el valor de `emisiones_co2` y es la única que se compara (`e > 0.3`).
- Las demás (`ma`, `pr`, `vu`, `ic`, `pa`, `ac`, `ii`, `if`, `ag`, `en`, `re`, `ni`, `fd`)
  solo «rellenan» posiciones: están cuantificadas con ∃ porque no importa su valor.
- La expresión es segura: `n`, `ip` y `e` están atadas a una posición de una relación.

### Comparación con la versión de tuplas

Tuplas (C2): { p.nombre | producto(p) ∧ ∃i ( impacto_ambiental(i) ∧ i.id_producto = p.id_producto ∧ i.emisiones_co2 > 0.3 ) }

| Aspecto | Cálculo de tuplas | Cálculo de dominios |
|---|---|---|
| Qué representa una variable | Un renglón completo (`p`, `i`) | Un valor de una columna (`n`, `ip`, `e`, …) |
| Variables usadas | 2: `p` (libre) e `i` (cuantificada) | 16: 1 libre (`n`) y 15 cuantificadas |
| Cómo se escribe la reunión | Con una igualdad explícita: `i.id_producto = p.id_producto` | Repitiendo la variable `ip` en las dos relaciones |
| Cómo se nombra una columna | Por su nombre: `i.emisiones_co2` | Por su posición dentro de la relación |
| Dependencia del esquema | Si se agrega una columna, la expresión no cambia | Si se agrega una columna, hay que reescribir todos los átomos |

**¿Cuál resulta más clara?** Para EcoData, la de **tuplas**. `producto` tiene 8 columnas e
`impacto_ambiental` tiene 9, así que la versión de dominios obliga a escribir 15 variables
que no aportan nada a la pregunta, y para leerla hay que contar posiciones. La de dominios
tiene una ventaja: la reunión queda implícita al compartir `ip`, y en relaciones con pocas
columnas (por ejemplo, `producto_material(ip, im)`) es igual de corta y muy legible. También
es la forma en que se escriben las consultas en Datalog y QBE.

### Comprobación

La expresión de dominios pide lo mismo que C2: un nombre `n` de producto para el que existe
un renglón de `impacto_ambiental` con el mismo `id_producto` y `emisiones_co2 > 0.3`. Con los
datos (0.095, 0.813 y 0.301) el resultado son las mismas **2 filas** que devolvieron
PostgreSQL y RelaX en C2: `Envase de vidrio para refresco de 355 ml` y
`Lata de aluminio para refresco de 355 ml`.

## Ejercicio 1.3. Una pregunta en tres lenguajes

La consulta de división de las Prácticas 6-8 (`consulta-21-division-relacional`) pregunta:
**«¿Qué productos fueron evaluados por todas las fuentes?»**

### (a) La división original

**Álgebra relacional** (pestaña *Álgebra Relacional* de RelaX):
```
π id_producto, id_fuente (impacto_ambiental) ÷ π id_fuente (fuente)
```

**Cálculo de tuplas** (pestaña *TRC*):
```
{ p.id_producto | producto(p) and not exists f (fuente(f)
  and not exists i (impacto_ambiental(i) and i.id_producto = p.id_producto
  and i.id_fuente = f.id_fuente)) }
```

**SQL** ([`calculo/d1-division-todas-fuentes.sql`](calculo/d1-division-todas-fuentes.sql)):
```sql
SELECT p.id_producto, p.nombre
FROM producto p
WHERE NOT EXISTS (SELECT 1
                  FROM fuente f
                  WHERE NOT EXISTS (SELECT 1
                                    FROM impacto_ambiental i
                                    WHERE i.id_producto = p.id_producto
                                      AND i.id_fuente = f.id_fuente))
ORDER BY p.id_producto;
```

**Resultado: 0 filas en los tres lenguajes.**
Capturas: ![División en álgebra](evidencias/calculo/d1-algebra-relax.png)
![División en TRC](evidencias/calculo/d1-trc-relax.png)

**Por qué es correcto que salga vacío:** en las Prácticas 6-8 el grupo de RelaX tenía una sola
fuente (la UANL), así que la división devolvía los 3 productos. La base reconstruida tiene las
3 fuentes de `002-datos-catalogos.sql` (INECC, UANL y UNAM), y solo la UANL tiene registros en
`impacto_ambiental`. Ningún producto fue evaluado por las tres, así que el cociente queda vacío.
El cambio en el resultado viene de los datos, no de la consulta.

### (b) La misma división con un resultado que no queda vacío

Para comprobar que los tres lenguajes coinciden en un caso con filas, se acota el divisor a las
fuentes de tipo artículo científico: **«¿Qué productos fueron evaluados por todas las fuentes
que son artículos científicos?»**

**Álgebra relacional:**
```
π id_producto, id_fuente (impacto_ambiental) ÷ π id_fuente (σ tipo = 'Artículo científico' (fuente))
```

**Cálculo de tuplas:**
```
{ p.id_producto | producto(p) and not exists f (fuente(f)
  and f.tipo = 'Artículo científico'
  and not exists i (impacto_ambiental(i) and i.id_producto = p.id_producto
  and i.id_fuente = f.id_fuente)) }
```

**SQL** ([`calculo/d2-division-articulos.sql`](calculo/d2-division-articulos.sql)):
```sql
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
```

**Resultado: 3 filas en los tres lenguajes** (`id_producto` 1, 2 y 3).
Capturas: ![División acotada en álgebra](evidencias/calculo/d2-algebra-relax.png)
![División acotada en TRC](evidencias/calculo/d2-trc-relax.png)

**Comprobación a mano:** la única fuente de tipo artículo científico es la UANL (id 2), y la
UANL tiene un registro de impacto para cada uno de los 3 productos.

### ¿Qué lenguaje dice *cómo* y cuáles dicen *qué*?

- **Álgebra relacional: dice cómo.** Es una secuencia de operaciones: primero proyecta
  `impacto_ambiental`, luego proyecta (y en (b) selecciona) `fuente`, y al final divide. El árbol
  que dibuja RelaX es justamente ese orden de pasos.
- **Cálculo de tuplas: dice qué.** Solo describe la condición que debe cumplir el producto
  («no existe una fuente de la que no tenga impacto») y no indica en qué orden recorrer las tablas.
- **SQL: también dice qué.** Es declarativo y su `WHERE NOT EXISTS … NOT EXISTS` es casi una
  traducción literal del cálculo de tuplas. El orden real de ejecución lo decide el optimizador de
  PostgreSQL (se puede ver con `EXPLAIN`, ejercicio 3.3).

SQL no tiene un operador de división, por eso se escribe con doble `NOT EXISTS`. Una alternativa
equivalente es contar: el producto cumple si el número de fuentes distintas que lo evaluaron es
igual al número total de fuentes (`GROUP BY … HAVING COUNT(DISTINCT id_fuente) = (SELECT COUNT(*) FROM fuente)`).
