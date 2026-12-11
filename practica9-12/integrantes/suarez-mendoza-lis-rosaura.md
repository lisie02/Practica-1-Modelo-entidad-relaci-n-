# Trabajo individual: Suárez Mendoza Lis Rosaura

**Boleta:** 2024440302 · **Grupo:** 3BV1 · **Proyecto:** EcoData (PostgreSQL 18)

Las tres consultas son propias: no repiten las 27 de `consultas.md` ni las de `calculo.md`.
Los archivos están en [`consultas/`](consultas/) y los resultados son los de la base reconstruida
con `scripts/reconstruir.sh`.

---

## I1. ¿Qué usuarios registrados nunca han iniciado sesión? (correlacionada)

```sql
SELECT u.nombre, u.rol, u.activo
FROM usuario_ecodata u
WHERE NOT EXISTS (SELECT 1
                  FROM usuario_sesion_ecodata s
                  WHERE s.id_usuario = u.id_usuario)
ORDER BY u.nombre;
```

**Resultado (1 fila):**

| nombre | rol | activo |
|---|---|---|
| Capturista Cuatro | capturista | f |

**Cálculo de tuplas:**
{ u.nombre, u.rol, u.activo | usuario_ecodata(u) ∧ ¬∃s ( usuario_sesion_ecodata(s) ∧ s.id_usuario = u.id_usuario ) }

**Álgebra relacional:**
π nombre, rol, activo (usuario_ecodata) − π nombre, rol, activo (usuario_ecodata ⋈ usuario_ecodata.id_usuario = usuario_sesion_ecodata.id_usuario usuario_sesion_ecodata)

**Comprobación:** hay 5 sesiones, de la administradora (2) y de las capturistas Uno, Dos y Tres. La
capturista Cuatro no tiene ninguna; además está inactiva (`activo = f`), lo cual es coherente.
**Por qué es correlacionada:** la subconsulta usa `u.id_usuario` de la consulta externa, así que se
evalúa para cada usuario.

---

## I2. ¿Cuántas solicitudes resolvió cada revisor, por decisión, y cuántos días tardó en promedio?

```sql
SELECT u.nombre AS revisor, t.estado,
       COUNT(*) AS solicitudes,
       ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_revision - t.fecha_solicitud)) / 86400), 1) AS dias_promedio
FROM (SELECT revisado_por, estado, fecha_solicitud, fecha_revision FROM solicitud_acceso
      UNION ALL
      SELECT revisado_por, estado, fecha_solicitud, fecha_revision FROM solicitud_acceso_historico) t
JOIN usuario_ecodata u ON u.id_usuario = t.revisado_por
WHERE t.estado IN ('aprobada', 'rechazada')
GROUP BY u.nombre, t.estado
ORDER BY t.estado;
```

**Resultado (2 filas):**

| revisor | estado | solicitudes | dias_promedio |
|---|---|---:|---:|
| Administradora EcoData | aprobada | 4 | 3.8 |
| Administradora EcoData | rechazada | 2 | 1.4 |

**Álgebra relacional (con agrupación γ):**
γ nombre, estado ; COUNT(*) → solicitudes, AVG(fecha_revision − fecha_solicitud) → dias_promedio (
σ estado = 'aprobada' ∨ estado = 'rechazada' (
(π revisado_por, estado, fecha_solicitud, fecha_revision (solicitud_acceso) ∪
π revisado_por, estado, fecha_solicitud, fecha_revision (solicitud_acceso_historico))
⋈ revisado_por = id_usuario usuario_ecodata ) )

**Comprobación a mano:** aprobadas: 5.0, 2.0, 4.0 y 4.1 días, promedio 3.8. Rechazadas: 1.9 y 1.0
días, promedio 1.4. Se usa `UNION ALL` con el histórico para que el resultado no cambie después de
archivar solicitudes con el ejercicio 2.4. En el álgebra, ∪ elimina duplicados y `UNION ALL` no; aquí
no hay renglones repetidos, porque una solicitud está en una sola de las dos tablas.

---

## I3. En cada categoría, ¿qué producto es el más consultado en la web? (correlacionada, con empates)

```sql
SELECT c.nombre AS categoria, p.nombre AS producto, p.consultas_totales
FROM producto p
JOIN categoria c ON c.id_categoria = p.id_categoria
WHERE p.consultas_totales = (SELECT MAX(p2.consultas_totales)
                             FROM producto p2
                             WHERE p2.id_categoria = p.id_categoria)
ORDER BY c.nombre;
```

**Resultado (3 filas):**

| categoria | producto | consultas_totales |
|---|---|---:|
| Envases para bebidas | Lata de aluminio para refresco de 355 ml | 12217 |
| Productos desechables | Popote de papel | 12058 |
| Productos reutilizables | Bolsa reutilizable de polipropileno | 12177 |

**Cálculo de tuplas** («no existe otro producto de la misma categoría con más consultas»):
{ p.nombre, p.consultas_totales | producto(p) ∧ ¬∃q ( producto(q) ∧ q.id_categoria = p.id_categoria ∧ q.consultas_totales > p.consultas_totales ) }

**Comprobación:** `consultas_totales` lo mantiene el disparador del ejercicio 4.2. Se comparó con
el conteo real: `SELECT COUNT(*) FROM bitacora_consulta WHERE id_producto = 3` también da 12 217
para la lata. Si dos productos empataran en el máximo, ambos aparecerían, porque la condición es
`=` contra el máximo y no `LIMIT 1`.

---

## Explicación de un disparador: `producto.consultas_totales` (ejercicio 4.2, disparador 3)

> **Nota para mí:** este texto es un borrador. Antes de entregarlo lo reescribo con mis propias
> palabras, porque en clase me lo van a preguntar.

Cada vez que alguien abre la ficha de un producto en la web, se guarda un renglón en
`bitacora_consulta`. Si quiero mostrar «los productos más consultados», tendría que contar todos esos
renglones cada vez, y ya son 120 000. Por eso guardo el total en la columna
`producto.consultas_totales` y uso disparadores para mantenerlo al día.

El disparador es **por sentencia**, no por renglón. Cuando se ejecuta un `INSERT`, PostgreSQL le
entrega en una tabla temporal llamada `nuevas` todos los renglones que se insertaron. El disparador
los agrupa por producto y hace **un solo `UPDATE` por producto** sumando cuántos llegaron. Con
`DELETE` usa la tabla `viejas` y resta. Con `UPDATE` resta las viejas y suma las nuevas, así que si
solo cambio el canal (`origen`) el total no cambia.

Lo elegí por sentencia por las cargas masivas. Si inserto 100 000 consultas en una sola sentencia,
un disparador por renglón haría 100 000 actualizaciones sobre solo 10 productos, y dejaría muchas
versiones muertas de esos renglones. Por sentencia hace como máximo 10.

Antes de crear los disparadores, la migración recalcula la columna con el conteo real. Si no, los
totales empezarían en cero y nunca cuadrarían. La prueba `pruebas/4.2-disparadores.sql` compara al
final `consultas_totales` con el `COUNT(*)` real y falla si algún producto queda descuadrado.

Ningún `CHECK` podía hacer esto, porque un `CHECK` no puede contar renglones de otra tabla.
