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

*(Pendiente: siguiente paso.)*

## Ejercicio 1.3. Una pregunta en tres lenguajes

*(Pendiente.)*
