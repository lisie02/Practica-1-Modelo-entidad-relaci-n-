# Parte 2. Crear y editar la base (EcoData, PostgreSQL 18)

## Ejercicio 2.1. La base desde cero

Un solo script, [`scripts/reconstruir.sh`](scripts/reconstruir.sh), hace todo:

1. `DROP DATABASE IF EXISTS ecodata WITH (FORCE)` y `CREATE DATABASE ecodata`.
2. Aplica en orden las migraciones de [`migraciones/`](migraciones/) (`001` a `021`) con
   `ON_ERROR_STOP`, así que el primer error detiene el script.
3. Imprime el conteo de renglones de cada tabla.

`WITH (FORCE)` cierra las conexiones abiertas a la base para que el `DROP` no falle.
Los roles (`rol_ecodata_*`, `usr_ecodata_*`, `ecodata_web`) son globales del servidor y no se
borran con la base. Por eso la migración 006 los crea solo si no existen, y el script se puede
correr dos veces seguidas.

Cómo se ejecutó dos veces seguidas (con el contenedor `db` encendido):

```powershell
docker compose up -d db
docker compose run --rm runner bash scripts/reconstruir.sh
docker compose run --rm runner bash scripts/reconstruir.sh | Out-File -Encoding utf8 practica9-12/evidencias/2.1-segunda-corrida.txt
docker compose down -v
```

Salida completa de la segunda corrida: [`evidencias/2.1-segunda-corrida.txt`](evidencias/2.1-segunda-corrida.txt).
Conteo de renglones por tabla que reportó:

| tabla | renglones |
|---|---:|
| bitacora_consulta | 120000 |
| categoria | 3 |
| categoria_3fn | 1 |
| fuente | 3 |
| fuente_3fn | 1 |
| impacto_ambiental | 3 |
| material | 8 |
| pais | 1 |
| practica_13_desnormalizada | 3 |
| producto | 10 |
| producto_3fn | 3 |
| producto_desechable | 3 |
| producto_material | 12 |
| producto_reutilizable | 4 |
| reporte_3fn | 3 |
| solicitud_acceso | 10 |
| solicitud_acceso_historico | 0 |
| usuario_ecodata | 5 |
| usuario_sesion_ecodata | 5 |

La segunda corrida da los mismos conteos que la primera: el script es repetible.

**Migraciones nuevas de este bloque:**

| Migración | Qué hace |
|---|---|
| `013-roles-usuario-y-solicitudes.sql` | Reconstruye la tabla `solicitud_acceso` y la columna `usuario_ecodata.rol`. `server.js` las usaba, pero no estaban en ningún script versionado. |
| `016-datos-prueba-usuarios.sql` | 5 usuarios, 5 sesiones y 10 solicitudes **ficticios** (`@ejemplo.com`, hashes no válidos), con fechas fijas. |
| `017-vistas.sql` | Las tres vistas del ejercicio 2.2 y sus permisos. |
| `018-historico-solicitudes.sql` | Tabla `solicitud_acceso_historico` del ejercicio 2.4. |
| `019-catalogo-ampliado.sql` | 7 productos y 4 materiales más para las consultas de la Parte 3 (sin mediciones inventadas). |
| `020-bitacora-consultas.sql` / `021-indice-bitacora.sql` | Bitácora sintética de 120 000 consultas y su índice (ejercicio 3.3). |

## Ejercicio 2.2. Vistas

Todas se crean en [`migraciones/017-vistas.sql`](migraciones/017-vistas.sql) y se prueban en
[`pruebas/2.2-vistas.sql`](pruebas/2.2-vistas.sql). El contenedor ejecuta esas pruebas, que
terminan con error si una comprobación falla.

### 1. Vista de reporte: `vista_reporte_impacto`

Oculta una reunión de **seis tablas**: `producto`, `categoria`, `producto_material`, `material`,
`impacto_ambiental` y `fuente`. Quien hace el reporte escribe `SELECT … FROM vista_reporte_impacto`
y no necesita conocer las llaves foráneas.

```sql
SELECT producto, material, fuente, emisiones_co2, nivel_impacto
FROM vista_reporte_impacto
ORDER BY emisiones_co2 DESC;
```

| producto | material | fuente | emisiones_co2 | nivel_impacto |
|---|---|---|---:|---|
| Envase de vidrio para refresco de 355 ml | Vidrio | UANL - Sustentabilidad de materiales para envasado de refrescos | 0.813000 | Alto (caso nacional) |
| Lata de aluminio para refresco de 355 ml | Aluminio | UANL - … | 0.301000 | Medio (caso nacional) |
| Botella PET para refresco de 355 ml | PET | UANL - … | 0.095000 | Bajo (caso nacional) |

3 filas: una por producto, porque cada producto tiene un material y un registro de impacto.

### 2. Vista de seguridad: `vista_usuarios_publica`

Muestra `id_usuario`, `nombre`, `rol`, `activo` y `fecha_registro`, y **omite** `correo` y
`password_hash`.

```sql
REVOKE ALL ON public.usuario_ecodata, public.usuario_sesion_ecodata, public.solicitud_acceso
       FROM rol_ecodata_consulta;
GRANT SELECT ON public.vista_usuarios_publica TO rol_ecodata_consulta;
```

**Por qué hace falta el `REVOKE`:** la migración 006 (Práctica 4) usa `ALTER DEFAULT PRIVILEGES`
para dar `SELECT` al rol de consulta sobre **toda tabla nueva**, y las tablas de usuarios se
crearon después. Sin el `REVOKE`, el rol de consulta podría leer los hashes de contraseña.

Prueba como `usr_ecodata_consulta` (miembro de `rol_ecodata_consulta`):

- `SELECT * FROM vista_usuarios_publica` → 5 filas, sin correo ni hash.
- `SELECT … FROM usuario_ecodata` → `ERROR: permission denied for table usuario_ecodata`.

La vista sí puede leer la tabla porque en PostgreSQL una vista se ejecuta con los permisos de su
dueño (el administrador), no con los del rol que la consulta.

### 3. Vista que intenta admitir UPDATE: `vista_materiales_reciclables`

```sql
CREATE VIEW public.vista_materiales_reciclables AS
SELECT id_material, nombre, tipo, reciclable
FROM public.material
WHERE reciclable = TRUE
WITH CHECK OPTION;
```

**¿El gestor la acepta como actualizable? Sí.** PostgreSQL hace *actualizable automáticamente*
una vista que lee de una sola tabla, sin `DISTINCT`, `GROUP BY`, agregados, `UNION` ni `LIMIT`,
y cuyas columnas son columnas simples de esa tabla. Por eso:

- `UPDATE vista_materiales_reciclables SET tipo = 'Plástico (PET)' WHERE nombre = 'PET'`
  → `UPDATE 1`, y el cambio aparece en la tabla `material`.
- `INSERT` de un material con `reciclable = FALSE` → `ERROR: new row violates check option for
  view "vista_materiales_reciclables"`. Sin `WITH CHECK OPTION`, el renglón se insertaría en
  `material` y «desaparecería» de la vista.
- Como contraste, `UPDATE vista_reporte_impacto …` → `ERROR: cannot update view
  "vista_reporte_impacto"` (SQLSTATE 55000), porque esa vista reúne seis tablas y PostgreSQL no
  sabe a cuál aplicar el cambio. Haría falta un disparador `INSTEAD OF`.

Las pruebas de `UPDATE` e `INSERT` se hacen dentro de `BEGIN … ROLLBACK`, así que no alteran los datos.

## Ejercicio 2.4. Edición de valores en lote

**Situación real de EcoData:** la tabla `solicitud_acceso` (registro desde la web) crece con
cada solicitud. Al cerrar un periodo se hacen tres cosas en **una sola transacción**
([`edicion/2.4-archivar-solicitudes.sql`](edicion/2.4-archivar-solicitudes.sql), con corte
`2026-06-01`):

1. **UPDATE:** las solicitudes que siguen `pendiente` desde antes del corte pasan a `rechazada`,
   con la observación «Vencida: sin revisión antes del cierre del periodo».
2. **INSERT desde una consulta:** `INSERT INTO solicitud_acceso_historico … SELECT … FROM
   solicitud_acceso WHERE estado IN ('aprobada','rechazada') AND fecha_solicitud < corte`.
3. **DELETE con subconsulta:** `DELETE FROM solicitud_acceso WHERE id_solicitud IN (SELECT
   id_solicitud FROM solicitud_acceso_historico)`.

Parte de la Práctica 5 (`practica5/sql/005-edicion-transacciones.sql`), que editaba productos
con `INSERT … VALUES`, `UPDATE` y `DELETE` dentro de transacciones. Aquí el `INSERT` toma sus
renglones de una consulta y el `DELETE` decide qué borrar con una subconsulta.

**Conteos reales:**

| Momento | solicitud_acceso | solicitud_acceso_historico | total |
|---|---:|---:|---:|
| Antes | 10 | 0 | 10 |
| Después | 4 | 6 | 10 |

Operaciones: `UPDATE 2`, `INSERT 0 6`, `DELETE 6`.

**Comprobación de que nada se perdió ni se duplicó:** el mismo script, antes del `COMMIT`,
compara el total antes y después (10 = 10) y cuenta los `id_solicitud` que están en ambas
tablas (0). Si alguna comprobación falla, lanza `RAISE EXCEPTION` y la transacción entera se
revierte. Además, `id_solicitud` es la llave primaria del histórico, así que archivar la misma
solicitud dos veces sería imposible.

**Comprobación a mano:** antes del corte había 3 aprobadas, 1 rechazada y 2 pendientes. El UPDATE
convierte las 2 pendientes, así que se archivan 3 + 1 + 2 = 6. Quedan 4 activas: 1 aprobada,
1 rechazada y 2 pendientes posteriores al corte. Una segunda ejecución no archiva nada y los
totales siguen en 10.

El histórico **no guarda `password_hash`**: una solicitud cerrada ya no necesita el hash de la contraseña.
