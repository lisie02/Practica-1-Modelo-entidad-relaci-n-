# Parte 4. Procedimientos almacenados y permisos

- Procedimientos: [`migraciones/023-procedimientos.sql`](migraciones/023-procedimientos.sql)
- Permisos: [`migraciones/024-permisos-procedimientos.sql`](migraciones/024-permisos-procedimientos.sql)
- Pruebas: [`pruebas/4.3-procedimientos.sql`](pruebas/4.3-procedimientos.sql) y
  [`pruebas/4.4-permisos-procedimientos.sql`](pruebas/4.4-permisos-procedimientos.sql). El contenedor las
  ejecuta dentro de `BEGIN … ROLLBACK`, así que no alteran los datos.

## Ejercicio 4.3. Procedimientos

### 1. `registrar_producto(p_nombre, p_categoria, p_tipo, p_materiales[], p_marca)`

**Operación real:** dar de alta un producto completo del catálogo. Antes había que hacer tres
`INSERT` a mano y en orden: `producto`, uno por material en `producto_material`, y uno en
`producto_reutilizable` o `producto_desechable` (la jerarquía ISA). Si fallaba el segundo, el
producto quedaba a medias.

- **Recibe parámetros:** nombre, categoría, tipo (`reutilizable` o `desechable`), arreglo de
  materiales y marca opcional.
- **Toca tres tablas:** `producto`, `producto_material` y `producto_reutilizable` o `producto_desechable`.
- **Valida antes de escribir:** el nombre no puede estar vacío; la categoría debe existir; el tipo
  debe ser válido y coherente con la categoría (un desechable no va en «Productos reutilizables»); debe
  haber al menos un material y todos deben existir en el catálogo; no puede repetirse el producto en
  la categoría.
- **Si algo falla:** `RAISE EXCEPTION` con un mensaje útil. En PostgreSQL, un error dentro de un
  `CALL` revierte todo lo que la llamada escribió, así que la base queda como estaba.

**Llamada exitosa:**
```sql
CALL registrar_producto('Termo de acero inoxidable de 1 litro', 'Productos reutilizables',
                        'reutilizable', ARRAY['Acero inoxidable', 'Silicón']);
-- NOTICE: Producto 11 registrado: "Termo de acero inoxidable de 1 litro" (reutilizable), 2 material(es).
```

**Llamadas rechazadas:**
```sql
CALL registrar_producto('Cepillo de dientes de bambú', 'Productos desechables',
                        'desechable', ARRAY['Bambú', 'Polipropileno']);
-- ERROR: Material(es) no registrados en el catálogo: Bambú.
-- HINT:  Primero registre el material en la tabla material.

CALL registrar_producto('Vaso de vidrio', 'Productos desechables', 'reutilizable', ARRAY['Vidrio']);
-- ERROR: Un producto de la categoría "Productos desechables" no puede ser de tipo reutilizable.
```

**Conteos:**

| Momento | producto | producto_material | producto_reutilizable | producto_desechable |
|---|---:|---:|---:|---:|
| Antes | 10 | 12 | 4 | 3 |
| Después de la llamada exitosa | 11 (+1) | 14 (+2) | 5 (+1) | 3 |
| Después de las dos rechazadas | 11 | 14 | 5 | 3 |

Las llamadas rechazadas no cambiaron ningún conteo; la prueba lo verifica y falla si no es así.

### 2. `cerrar_periodo_solicitudes(p_corte, INOUT p_archivadas)`

**Operación real:** la del ejercicio 2.4 convertida en procedimiento, para que el cierre de periodo
se haga siempre igual. Toca `solicitud_acceso` y `solicitud_acceso_historico`. Rechaza una fecha de
corte nula o futura, comprueba que el total de solicitudes no cambie y devuelve cuántas archivó.

```sql
CALL cerrar_periodo_solicitudes(TIMESTAMPTZ '2026-06-01 00:00-06');
-- p_archivadas = 6;  solicitud_acceso: 10 → 4;  solicitud_acceso_historico: 0 → 6

CALL cerrar_periodo_solicitudes(now() + INTERVAL '1 year');
-- ERROR: La fecha de corte (…) no puede ser nula ni futura.
```

### Portabilidad (relación con el ejercicio 2.3)

En MariaDB/MySQL habría que reescribir ambos procedimientos:

| PostgreSQL (PL/pgSQL) | MariaDB / MySQL |
|---|---|
| `CREATE PROCEDURE … LANGUAGE plpgsql AS $$ … $$` | `DELIMITER //` y `CREATE PROCEDURE … BEGIN … END//` |
| `RAISE EXCEPTION 'texto %', valor USING HINT = …` | `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = CONCAT(…)`, sin `HINT` |
| Parámetro `TEXT[]` y `unnest(...)`, `= ANY(...)` | No hay arreglos: se pasaría una cadena separada por comas o JSON (`JSON_TABLE`) |
| Un error revierte toda la llamada automáticamente | Hay que declarar `DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END` y abrir la transacción con `START TRANSACTION` dentro del procedimiento |
| `SECURITY DEFINER` | `SQL SECURITY DEFINER` (existe, con otra sintaxis) |
| `GET DIAGNOSTICS v = ROW_COUNT` | `ROW_COUNT()` |
| `INOUT p_archivadas INT` | `INOUT p_archivadas INT` (igual), pero se llama con una variable de sesión `@n` |
| `RAISE NOTICE` | No existe; se usa `SELECT 'mensaje'` |

## Ejercicio 4.4. Permisos sobre procedimientos

**Cambio (migración 024):**

```sql
REVOKE INSERT, UPDATE, DELETE ON producto, producto_material FROM rol_ecodata_app;
GRANT EXECUTE ON PROCEDURE registrar_producto(TEXT, TEXT, TEXT, TEXT[], TEXT) TO rol_ecodata_app;
GRANT EXECUTE ON PROCEDURE cerrar_periodo_solicitudes(TIMESTAMPTZ, INT) TO rol_ecodata_admin;
```

Además, en la migración 023: `REVOKE EXECUTE … FROM PUBLIC`. **Por omisión PostgreSQL deja ejecutar
cualquier función o procedimiento a todos los roles**; sin esa línea, el `GRANT` no restringiría nada.

**Por qué `SECURITY DEFINER`:** el procedimiento se ejecuta con los permisos de su dueño (el
administrador), no con los de quien lo llama. Así `usr_ecodata_app` puede dar de alta productos, e
incluso escribir en `producto_reutilizable`, en la que nunca tuvo permisos desde la Práctica 4, **pero
solo a través de las validaciones del procedimiento**. Se fija `SET search_path = public, pg_temp`
para que nadie pueda engañar al procedimiento creando una tabla con el mismo nombre en otro esquema.

**Demostración (como `usr_ecodata_app`):**

| Acción | Resultado |
|---|---|
| `INSERT INTO producto (nombre, id_categoria) VALUES ('Producto directo', 1)` | `ERROR: permission denied for table producto` |
| `CALL registrar_producto('Botella de vidrio con funda de silicón', 'Productos reutilizables', 'reutilizable', ARRAY['Vidrio','Silicón'])` | `CALL` exitoso: el producto aparece en `producto` |
| `CALL cerrar_periodo_solicitudes(…)` | `ERROR: permission denied for procedure cerrar_periodo_solicitudes` |

Privilegios efectivos comprobados con `has_table_privilege` y `has_function_privilege`:
`rol_ecodata_app` tiene `SELECT` pero no `INSERT` en `producto` y `producto_material`, y sí tiene
`EXECUTE` sobre `registrar_producto`; `rol_ecodata_consulta` no puede ejecutarlo.

## Matriz de permisos actualizada (Práctica 4 → Prácticas 9-12)

S = SELECT, I = INSERT, U = UPDATE, D = DELETE, X = EXECUTE, — = sin permiso.
Los cambios de este bloque están en **negritas**. La tabla se obtuvo de la base con
`has_table_privilege` y `has_function_privilege`, no se escribió de memoria.

| Objeto | rol_ecodata_app | rol_ecodata_consulta | rol_ecodata_admin |
|---|---|---|---|
| categoria, fuente, material, impacto_ambiental | S, I | S | S, I, U, D |
| pais | — | S | S, I, U, D |
| producto, producto_material | S **(I retirado, 024)** | S | S, I, U, D |
| producto_reutilizable, producto_desechable | — | S | S, I, U, D |
| usuario_ecodata, usuario_sesion_ecodata, solicitud_acceso | S, I | **— (retirado, 017)** | S, I, U, D |
| vista_usuarios_publica | S, I | **S (017)** | S, I, U, D |
| vista_reporte_impacto, vista_materiales_reciclables | S, I | S | S, I, U, D |
| solicitud_acceso_historico | S, I | **— (018)** | S, I, U, D |
| auditoria_impacto | **solo I (022)** | **— (022)** | S, I, U, D |
| bitacora_consulta | S, I | S | S, I, U, D |
| `registrar_producto(...)` | **X (024)** | — | — (lo ejecuta el dueño) |
| `cerrar_periodo_solicitudes(...)` | — | — | **X (024)** |

**Observación pendiente:** los permisos predeterminados de la migración 006
(`ALTER DEFAULT PRIVILEGES … GRANT SELECT, INSERT ON TABLES TO rol_ecodata_app`) dan al rol de
aplicación de carga `SELECT` e `INSERT` sobre **toda tabla nueva**, incluidas las de usuarios de la web,
que no necesita. Conviene retirarlos en una migración posterior y otorgar tabla por tabla.

El rol `ecodata_web` (el de `server.js`, migraciones 014 y 015) no cambia en este bloque.
