# Ejercicio 3.3. Rendimiento: efecto de un índice

## Tabla y consulta

- **Tabla:** `bitacora_consulta` (migración 020): cada renglón es una consulta a la ficha de un
  producto en la web de EcoData, con producto, usuario (o `NULL` si es visitante), fecha y canal.
  Tiene **120 000 renglones sintéticos**, generados con `setseed` fija, así que siempre son los mismos.
- **Pregunta del dominio:** ¿cuántas veces se consultaron fichas de productos el 15 de marzo de
  2026, por canal de origen?

```sql
SELECT origen, COUNT(*) AS consultas
FROM bitacora_consulta
WHERE consultado_en >= TIMESTAMPTZ '2026-03-15 00:00-06'
  AND consultado_en <  TIMESTAMPTZ '2026-03-16 00:00-06'
GROUP BY origen;
```

- **Índice:** `CREATE INDEX idx_bitacora_consultado_en ON bitacora_consulta (consultado_en);`
  (migración 021).
- **Script de medición:** [`rendimiento/3.3-rendimiento.sql`](rendimiento/3.3-rendimiento.sql).
  Quita el índice, ejecuta `ANALYZE`, mide, crea el índice, vuelve a ejecutar `ANALYZE` y mide otra vez.
- **Salida completa:** [`evidencias/3.3-rendimiento.txt`](evidencias/3.3-rendimiento.txt).

Cómo se ejecutó (PostgreSQL 18 en el contenedor):

```powershell
docker compose up -d db
docker compose run --rm runner bash scripts/reconstruir.sh
docker compose run --rm runner psql -X -d ecodata -f rendimiento/3.3-rendimiento.sql | Out-File -Encoding utf8 practica9-12/evidencias/3.3-rendimiento.txt
```

## 1. Plan ANTES del índice

```
GroupAggregate  (actual time=… rows=3)
  ->  Sort  (Sort Key: origen)
        ->  Seq Scan on bitacora_consulta  (actual rows=352)
              Filter: ((consultado_en >= …) AND (consultado_en < …))
              Rows Removed by Filter: 119648
Execution Time: 12.019 ms
```

Sin índice, PostgreSQL lee **los 120 000 renglones** (`Seq Scan`) y descarta 119 648 para quedarse
con 352.

## 2. Plan DESPUÉS del índice (con `ANALYZE`)

```
HashAggregate  (rows=3)
  ->  Bitmap Heap Scan on bitacora_consulta  (actual rows=352)
        Recheck Cond: ((consultado_en >= …) AND (consultado_en < …))
        ->  Bitmap Index Scan on idx_bitacora_consultado_en  (actual rows=352)
              Index Cond: ((consultado_en >= …) AND (consultado_en < …))
Execution Time: 0.617 ms
```

Resultado de la consulta en ambos casos: `api` 70, `movil` 58, `web` 224 (352 en total).

## 3. Qué cambió

| | Antes | Después |
|---|---|---|
| Operador de acceso | `Seq Scan` (recorre toda la tabla) | `Bitmap Index Scan` + `Bitmap Heap Scan` |
| Renglones leídos de la tabla | 120 000 | 352 (solo los del día, en unas 290 páginas) |
| Agregación | `Sort` + `GroupAggregate` | `HashAggregate` |
| Tiempo de ejecución | 12.019 ms | 0.617 ms |

**Mejora: unas 19.5 veces más rápida** (12.019 ms ÷ 0.617 ms).

En palabras simples: el índice es una lista ordenada por fecha que apunta a cada renglón.
PostgreSQL busca en ella el rango del 15 de marzo, marca en un *mapa de bits* qué páginas de la tabla
contienen esos renglones (`Bitmap Index Scan`) y luego lee solo esas páginas (`Bitmap Heap Scan`).
El *Recheck Cond* vuelve a comprobar la condición en cada renglón leído. Como ahora llegan pocos
renglones al agrupamiento, el planificador prefiere `HashAggregate` en lugar de ordenar.

Esto coincide con la referencia del PDF (PostgreSQL 18 con 300 000 renglones: de `Seq Scan` a
`Bitmap Index Scan`).

## 4. Una consulta que NO aprovecha el índice

```sql
SELECT origen, COUNT(*)
FROM bitacora_consulta
WHERE date_trunc('day', consultado_en AT TIME ZONE 'America/Mexico_City') = TIMESTAMP '2026-03-15'
GROUP BY origen;
```

Pregunta lo mismo y devuelve las mismas 352 filas, pero el plan vuelve a ser **`Seq Scan`**
(55.823 ms). **Por qué:** el índice guarda `consultado_en` tal cual, y aquí la columna está
dentro de una función (`date_trunc(… AT TIME ZONE …)`). PostgreSQL tendría que calcular esa función
en cada renglón para compararla, así que no puede buscar en el índice. Hay dos soluciones: escribir
la condición como rango sobre la columna sin transformar (la consulta original) o crear un índice de
expresión sobre `date_trunc(...)`.

Segundo caso: con `WHERE consultado_en >= '2026-01-15'` el filtro abarca 115 322 de 120 000
renglones (96 %). Aunque la columna tiene índice, el planificador elige `Seq Scan` porque leer casi
toda la tabla en orden es más barato que saltar del índice a la tabla 115 000 veces.

## 5. El costo del índice

| | Sin índice | Con índice |
|---|---|---|
| Espacio | tabla: 7368 kB | + índice: **2656 kB (36 % del tamaño de la tabla)** |
| `INSERT` masivo de 100 000 renglones | 1139 ms | 1141 ms |
| Crear el índice | — | 75.8 ms |

Cada `INSERT` con índice debe además agregar la nueva fecha en su lugar dentro del índice. **En esta
medición la diferencia fue mínima (1139 ms contra 1141 ms, +0.2 %), dentro de la variación normal entre
corridas.** La razón es que las 100 000 fechas de prueba son consecutivas y posteriores a todas las
existentes, así que siempre se agregan al final del índice B-tree, que es el caso más barato. Casi todo
el tiempo se va en escribir los renglones de la tabla y el registro de transacciones (WAL). Con fechas
desordenadas, o con varios índices sobre la tabla, el costo sería mayor. El costo que sí se ve claramente es
el **espacio**: 2656 kB más, un 36 % del tamaño de la tabla.

Los dos `INSERT` se hacen dentro de
`BEGIN … ROLLBACK` y después se ejecuta `VACUUM ANALYZE`, para no dejar datos de prueba ni
renglones muertos que alteren las mediciones. En una carga masiva real conviene borrar el índice,
cargar los datos y volver a crearlo, porque construirlo una sola vez (75.8 ms) es más barato
que actualizarlo renglón por renglón.

> Medición tomada con las migraciones 001 a 021, antes de crear los disparadores del ejercicio 4.2.
>
> `EXPLAIN` no es parte de ANSI SQL: la forma del plan y los tiempos cambian con cada gestor,
> versión y máquina. Los tiempos de este documento son los del contenedor de PostgreSQL 18.
