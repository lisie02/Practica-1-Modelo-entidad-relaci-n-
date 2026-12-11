# Ejercicio 3.4. El almacén asignado: `PublicMunicipalWorks_DWH` (obras públicas de Temascaltepec)

**Fuente:** González Casiano, U., Maldonado Mejía, M. T., & Hurtado Avilés, G. (2026). *A Dimensional
Data Warehouse for Geospatial Monitoring of Municipal Public Works, with an Evolution Path Toward a
Lakehouse Architecture*. Repositorio: https://github.com/gabrielhuav/PublicMunicipalWorks_DWH
(fork del equipo: https://github.com/lisie02/PublicMunicipalWorks_DWH).

Como ya se documentó en la Práctica 4 (`practica4/proyecto-asignado/datos-obras.md`), **los datos
son sintéticos**: los produce `scripts/generate_synthetic_data.py` con semilla 42. No son registros
reales del municipio.

## Cómo se reproduce

Los scripts del almacén se copiaron sin cambios en [`almacen/dwh/`](almacen/dwh/), desde el commit
`6fdf9a7` del fork (23/10/2026). Son el DDL operacional, el esquema del almacén, las funciones y
disparadores, y el generador. Su licencia MIT está en `almacen/dwh/LICENSE.md`.

```powershell
docker compose --profile almacen up --abort-on-container-exit --exit-code-from almacen-runner almacen-db almacen-runner
docker compose --profile almacen down -v
```

El servicio `almacen-runner` ([`almacen/correr_almacen.py`](almacen/correr_almacen.py)) crea el
almacén en PostgreSQL 16, lo puebla con el generador (con `Faker` fijado a la versión 40.69.0 en
`almacen/requirements.txt`), imprime las cifras generales y ejecuta las tres consultas de
[`almacen/consultas/`](almacen/consultas/). Salida completa:
[`evidencias/3.4-almacen.txt`](evidencias/3.4-almacen.txt).

## Las tres consultas analíticas

### A1. Presupuesto y obras por comunidad, con su lugar (dimensión región; `RANK()` y `SUM() OVER ()`)

```sql
WITH ultimo_mes AS (
    SELECT DISTINCT ON (f.obra_key) f.obra_key, f.presupuesto_total
    FROM warehouse.fact_obra_mensual f
    ORDER BY f.obra_key, f.tiempo_key DESC
)
SELECT r.comunidad,
       COUNT(*)                                                AS obras,
       SUM(u.presupuesto_total)                                AS presupuesto,
       RANK() OVER (ORDER BY SUM(u.presupuesto_total) DESC)    AS lugar,
       ROUND(100 * SUM(u.presupuesto_total) / SUM(SUM(u.presupuesto_total)) OVER (), 2) AS porcentaje,
       SUM(SUM(u.presupuesto_total)) OVER ()                   AS presupuesto_total_municipio,
       COUNT(*) OVER ()                                        AS comunidades
FROM ultimo_mes u
JOIN warehouse.dim_obra o   ON o.obra_key = u.obra_key
JOIN warehouse.dim_region r ON r.region_key = o.region_key
GROUP BY r.comunidad
ORDER BY lugar, r.comunidad
LIMIT 10;
```

Resultado (10 primeras de 55 comunidades):

| comunidad | obras | presupuesto | lugar | % | total municipio | comunidades |
|---|---:|---:|---:|---:|---:|---:|
| El Cerrito | 26 | 3,600,478.01 | 1 | 2.83 | 127,400,000.00 | 55 |
| La Venta | 28 | 3,490,904.48 | 2 | 2.74 | 127,400,000.00 | 55 |
| El Capulín | 26 | 3,469,064.92 | 3 | 2.72 | 127,400,000.00 | 55 |
| San Pedro de los Baños | 22 | 3,410,027.62 | 4 | 2.68 | 127,400,000.00 | 55 |
| La Cofradía | 30 | 3,279,096.74 | 5 | 2.57 | 127,400,000.00 | 55 |
| Santa María Nativitas | 24 | 3,193,058.04 | 6 | 2.51 | 127,400,000.00 | 55 |
| La Palmilla | 23 | 3,154,674.02 | 7 | 2.48 | 127,400,000.00 | 55 |
| El Tule | 34 | 3,105,905.56 | 8 | 2.44 | 127,400,000.00 | 55 |
| San José | 24 | 3,027,820.69 | 9 | 2.38 | 127,400,000.00 | 55 |
| La Ciénega | 27 | 2,935,547.13 | 10 | 2.30 | 127,400,000.00 | 55 |

`SUM(SUM(...)) OVER ()` es una ventana sobre el resultado ya agrupado: suma los presupuestos de las
55 comunidades. Por eso cada renglón puede mostrar su porcentaje del total sin otra consulta.

### A2. Registros obra-mes por trimestre, con retraso y acumulado (dimensión tiempo; `SUM() OVER (ORDER BY …)`)

```sql
SELECT t.anio, t.trimestre,
       COUNT(*)                                              AS registros_obra_mes,
       COUNT(*) FILTER (WHERE f.tiene_retraso)               AS con_retraso,
       ROUND(100.0 * COUNT(*) FILTER (WHERE f.tiene_retraso) / COUNT(*), 1) AS pct_retraso,
       SUM(COUNT(*)) OVER (ORDER BY t.anio, t.trimestre)     AS acumulado
FROM warehouse.fact_obra_mensual f
JOIN warehouse.dim_tiempo t ON t.tiempo_key = f.tiempo_key
GROUP BY t.anio, t.trimestre
ORDER BY t.anio, t.trimestre;
```

| año | trim. | registros | con retraso | % retraso | acumulado |
|---|---:|---:|---:|---:|---:|
| 2024 | 1 | 3,741 | 0 | 0.0 | 3,741 |
| 2024 | 2 | 3,741 | 0 | 0.0 | 7,482 |
| 2024 | 3 | 3,741 | 25 | 0.7 | 11,223 |
| 2024 | 4 | 3,741 | 153 | 4.1 | 14,964 |
| 2025 | 1 | 3,741 | 372 | 9.9 | 18,705 |
| 2025 | 2 | 3,741 | 636 | 17.0 | 22,446 |
| 2025 | 3 | 3,741 | 1,057 | 28.3 | 26,187 |
| 2025 | 4 | 3,741 | 1,495 | 40.0 | 29,928 |

Cada trimestre tiene 3 meses × 1,247 obras = 3,741 renglones, y 8 trimestres dan 29,928. El
porcentaje con retraso (`tiene_retraso`: más de 60 días después de la fecha final planeada) crece con
el tiempo, porque cada mes más obras rebasan su fecha de término.

### A3. Alertas de los criterios C1–C3 por año (dimensión tiempo; `SUM() OVER (PARTITION BY criterio)`)

Usa la vista `warehouse.v_anomalias_deteccion` del propio almacén:
- **C1:** costo acumulado a más de 3 desviaciones estándar de la media del mes.
- **C2:** más de 120 días de retraso.
- **C3:** avance físico menor a 30 % con avance financiero mayor a 80 %.

| criterio | año | alertas | total del criterio | % del criterio |
|---|---:|---:|---:|---:|
| C1 desviación de costo | 2024 | 253 | 500 | 50.6 |
| C1 desviación de costo | 2025 | 247 | 500 | 49.4 |
| C2 retraso | 2024 | 58 | 2,697 | 2.2 |
| C2 retraso | 2025 | 2,639 | 2,697 | 97.8 |
| C3 inconsistencia | 2024 | 29 | 29 | 100.0 |
| C3 inconsistencia | 2025 | 0 | 29 | 0.0 |

(Consulta completa en [`almacen/consultas/a3-anomalias-por-anio.sql`](almacen/consultas/a3-anomalias-por-anio.sql).)

## Comparación con lo que reporta el proyecto

El README del repositorio publica una tabla «Claim in the chapter / Measured in the container».

| Cifra | Artículo / README | Mi almacén | ¿Coincide? |
|---|---|---|---|
| Obras | 1,247 | 1,247 | Sí |
| Comunidades | 55 | 55 (A1) | Sí |
| Presupuesto total | $127.4 M (`$127,400,000.00` exactamente) | 127,400,000.00 (A1) | Sí |
| Renglones de `fact_obra_mensual` | 29,928 | 29,928 (A2, acumulado final) | Sí |
| Propuestas / votos | 2,156 / 8,723 | 2,156 / 8,723 | Sí |
| Alertas C1 | 519 | **500** | **No** (−19) |
| Alertas C2 | 2,481 | **2,697** | **No** (+216) |
| Alertas C3 | 24 | **29** | **No** (+5) |

**Explicación de las diferencias.** Las cifras que el generador fija por diseño coinciden
exactamente: totales de obras, presupuesto, propuestas, votos y renglones. Las que dependen del
sorteo de cada obra (fechas, avances, costos) no coinciden. Lo que comprobé:

1. **No es por usar otra versión del código.** El generador y la vista que copié son idénticos a los
   del repositorio original (`diff` sin diferencias). Además, la línea del README con 519/2,481/24 se
   confirmó el 10/08/2026 a las 23:07, después del último cambio al generador y a la vista (22:47 del
   mismo día).
2. **Mi resultado es reproducible:** dos poblaciones desde cero dieron exactamente 500/2,697/29.
3. **Causa más probable: la versión de Faker.** La fecha de inicio de cada obra la sortea Faker
   (`fake.date_between(...)`), y justo antes cada obra consume números del mismo generador con
   `fake.paragraph(...)`. Faker usa su propio generador aleatorio, separado de `random.seed(42)`. Cuántos
   números consume `paragraph` y cómo calcula `date_between` dependen de la versión de la biblioteca,
   y el repositorio no fija esa versión. Con otra versión, cada obra recibe otras fechas, y C1–C3 dependen
   de las fechas (retraso, avance y costo acumulado de cada mes). Los totales fijos no cambian. Un factor
   secundario: el generador lee las llaves de las dimensiones con `SELECT … FROM warehouse.dim_region`
   **sin `ORDER BY`** antes de sortear sobre ellas.

**Conclusión:** el almacén reproduce todas las cifras estructurales del artículo. Las cifras de
anomalías dependen de las versiones de las bibliotecas con que se genera la población sintética.
Para que fueran comparables, el repositorio debería fijar la versión de Faker (aquí se fijó en
`almacen/requirements.txt`) y ordenar explícitamente (`ORDER BY`) las listas sobre las que sortea.
