# Parte 4. Disparadores

> Una regla en un disparador se cumple sin importar qué programa escriba en la base, pero queda
> oculta: quien lea `server.js` no la verá. Por eso aquí solo se usan disparadores cuando una
> restricción declarativa (`CHECK`, `UNIQUE`, llave foránea) no alcanza, y cada caso lo justifica.

- Ejercicio 4.1 (`grupos.inscritos` en `universidad_avanzada`): ver la sección al final.
- Ejercicio 4.2 (EcoData): [`migraciones/022-disparadores.sql`](migraciones/022-disparadores.sql).
  Las pruebas están en [`pruebas/4.2-disparadores.sql`](pruebas/4.2-disparadores.sql); el contenedor
  las ejecuta y termina con error si una falla.

Disparadores que ya existían: `trg_disyuncion_reutilizable` y `trg_disyuncion_desechable`
(migración 001), que impiden que un producto sea reutilizable y desechable a la vez. Tampoco eso se
puede expresar con un `CHECK`, porque involucra dos tablas.

## Ejercicio 4.2. Disparadores de EcoData

### 1. BEFORE que rechaza: `trg_impacto_producto_activo`

| | |
|---|---|
| **Regla del dominio** | Un producto desactivado (borrado lógico, `producto.activo = FALSE`, migración 009) ya no forma parte del catálogo: no debe recibir mediciones de impacto nuevas. |
| **Tabla y momento** | `BEFORE INSERT OR UPDATE OF id_producto ON impacto_ambiental`, `FOR EACH ROW` |
| **Por qué no basta una restricción** | Un `CHECK` solo puede ver las columnas del renglón que se inserta, no `producto.activo`, que está en otra tabla. La llave foránea `impacto_ambiental → producto` solo exige que el producto **exista**, no que esté activo. |
| **Mensaje** | `No se puede registrar una medición para "Bolsa reutilizable de polipropileno": el producto está desactivado.` Con la pista: «Reactive el producto (activo = TRUE) o registre la medición en otro producto». |

- **Prueba en que actúa:** se desactiva la bolsa de polipropileno y se intenta insertar una medición.
  Resultado: rechazada con el mensaje anterior (SQLSTATE 23000).
- **Prueba en que no debe actuar:** medición para el termo, que está activo. Resultado: `INSERT 0 1`.
- **¿Por renglón o por sentencia?** Por renglón: necesita `NEW.id_producto` de cada medición.
- **Carga masiva de 100 000 mediciones:** se ejecutaría 100 000 veces, y cada vez busca un
  producto por su llave primaria (una búsqueda por índice, muy barata). Agrega algo de tiempo, pero no
  bloquea ni reescribe otras tablas. Si una sola medición es de un producto inactivo, la sentencia
  completa se revierte, lo cual es deseable en una carga.

### 2. AFTER de auditoría: `trg_auditoria_impacto`

| | |
|---|---|
| **Regla del dominio** | Las mediciones ambientales son el dato más delicado de EcoData: se debe saber quién cambió qué medición y cuándo. |
| **Tabla y momento** | `AFTER INSERT OR UPDATE OR DELETE ON impacto_ambiental`, `FOR EACH ROW` |
| **Qué guarda** | En `auditoria_impacto`: la operación, el `id_impacto`, el renglón anterior y el nuevo completos (en `JSONB`), el rol de PostgreSQL (`current_user`), el usuario de la web (si la aplicación lo informa con `SET ecodata.usuario_app = '…'`) y la hora (`clock_timestamp()`). |
| **Por qué no basta una restricción** | Las restricciones solo aceptan o rechazan un cambio, no pueden escribir en otra tabla. La auditoría tiene que ocurrir aunque el cambio venga de `psql`, de `server.js` o de un script de carga. |
| **Permisos** | La función no es `SECURITY DEFINER`, para que `current_user` sea el rol real que hace el cambio. Por eso el rol de la aplicación tiene **solo `INSERT`** en `auditoria_impacto`: no puede leer, cambiar ni borrar registros anteriores. El rol de consulta no tiene ningún permiso sobre ella. |

- **Prueba en que actúa:** el `INSERT` de la medición del termo y un `UPDATE` de su energía (de 1.00 a
  1.50) dejan 2 registros: `INSERT` con `energia_despues = 1.00`, y `UPDATE` con `energia_antes = 1.00`,
  `energia_despues = 1.50` y `usuario_app = capturista1@ejemplo.com`.
- **Prueba en que no debe actuar:** `UPDATE impacto_ambiental … WHERE id_impacto = -1` modifica
  0 renglones y no agrega registros.
- **¿Por renglón o por sentencia?** Por renglón: cada medición modificada necesita su propio registro
  con sus valores anteriores y nuevos. Por eso un `UPDATE` que no toca renglones no audita nada; un
  disparador por sentencia sí se habría ejecutado una vez.
- **Carga masiva de 100 000 mediciones:** escribiría 100 000 renglones más en `auditoria_impacto`, así
  que la carga hace el doble de escrituras y la auditoría crece igual que la tabla. Si una carga masiva
  ya queda registrada por otro medio (por ejemplo, el archivo CSV versionado), se puede desactivar
  temporalmente con `ALTER TABLE impacto_ambiental DISABLE TRIGGER trg_auditoria_impacto`, o cambiarlo a
  un disparador por sentencia que guarde un solo registro con el número de renglones.

### 3. Dato derivado: `producto.consultas_totales`

| | |
|---|---|
| **Regla del dominio** | `producto.consultas_totales` debe ser igual al número de renglones de `bitacora_consulta` de ese producto. |
| **Tabla y momento** | `AFTER INSERT`, `AFTER DELETE` y `AFTER UPDATE ON bitacora_consulta`, **`FOR EACH STATEMENT`**, con tablas de transición (`REFERENCING NEW TABLE AS nuevas` / `OLD TABLE AS viejas`). |
| **Por qué se guarda en lugar de calcularse** | La web mostraría «los productos más consultados» en cada página. Calcularlo es un `COUNT(*)` con `GROUP BY` sobre 120 000 renglones (y la bitácora crece con cada visita) en **cada** carga de página. Guardarlo convierte esa consulta en leer 10 renglones de `producto`. A cambio, cada escritura en la bitácora paga un poco más. Es razonable porque se lee mucho más de lo que se escribe por renglón. |
| **Por qué no basta una restricción** | Ningún `CHECK` puede contar renglones de otra tabla, y un `DEFAULT` solo se aplica al insertar. Además de comprobar el valor, hay que **mantenerlo**. |
| **Punto de partida** | La migración 022 primero recalcula `consultas_totales` con el conteo real de los 120 000 renglones ya cargados, y luego crea los disparadores. Si se crearan sin recalcular, los totales empezarían en 0 y quedarían descuadrados. |

- **Prueba en que actúa:** 3 consultas nuevas al popote, en una sentencia. Su total pasa de 12 058 a 12 061.
- **Prueba en que no debe cambiar el total:** un `UPDATE` que solo cambia `origen` deja el total en
  12 061. El disparador se ejecuta, pero resta y suma lo mismo. PostgreSQL no permite tablas de
  transición en un disparador `UPDATE OF columna`, por eso no se puede limitar a cambios de `id_producto`.
- **Cambio de producto y borrado:** pasar 3 consultas del popote al termo y borrar 500 consultas
  también cuadra.
- **Comprobación:** una consulta compara `consultas_totales` con el `COUNT(*)` real de cada producto.
  Resultado: **0 productos descuadrados** después de todas las operaciones.
- **¿Por renglón o por sentencia?** **Por sentencia.** Las tablas de transición contienen todos los
  renglones que afectó la sentencia; el disparador los agrupa por producto y hace **un solo `UPDATE`
  por producto**.
- **Carga masiva de 100 000 renglones:** en la prueba, una sola sentencia con 100 000 renglones tardó
  unos 2035 ms (2 s) con el disparador incluido, y lo cuadró todo. Con un disparador **por renglón**,
  serían 100 000 `UPDATE` sobre solo 10 renglones de `producto`: cada uno deja una versión muerta del
  renglón (que después debe limpiar `VACUUM`), y dos cargas simultáneas se bloquearían esperando el
  mismo renglón de producto.

## Ejercicio 4.1. El dato derivado de la Práctica 5.1 (`grupos.inscritos`)

- Script: [`universidad/4.1-inscritos-disparadores.sql`](universidad/4.1-inscritos-disparadores.sql),
  ejecutado por [`universidad/correr.sh`](universidad/correr.sh) (perfil `universidad` de `compose.yaml`).
- Gestor: MariaDB 11.4 (dialecto MySQL), con los datos revisados para 2027-1.
- Salida: [`evidencias/3.2-4.1-universidad.txt`](evidencias/3.2-4.1-universidad.txt).
- **Se trabaja en una copia, `universidad_copia`** (hecha con `mariadb-dump`). En la base original,
  `inscritos` es la cifra oficial de control escolar y la usa la pregunta 36.

**Decisión:** en la copia, `inscritos` significa «renglones de `inscripciones` del grupo», contando
todos los estados.

**1. Recalcular.** Antes, los **24 grupos** estaban descuadrados: por ejemplo, CS101-A decía 35
inscritos y tenía 2 renglones, porque la cifra oficial cuenta alumnos que no están en esta base de
ejemplo. Se ejecutó `UPDATE grupos g SET inscritos = (SELECT COUNT(*) FROM inscripciones i WHERE
i.id_grupo = g.id_grupo)`, y después quedaron **0 descuadrados**.

**2. Disparadores** (todos `AFTER … FOR EACH ROW`; MariaDB/MySQL no tiene disparadores por sentencia):

| Operación | Disparador | Efecto |
|---|---|---|
| Alta | `trg_insc_alta` (AFTER INSERT) | `inscritos + 1` en el grupo nuevo |
| Baja | `trg_insc_baja` (AFTER DELETE) | `inscritos − 1` en el grupo anterior |
| Cambio de grupo | `trg_insc_cambio_grupo` (AFTER UPDATE) | Si cambió `id_grupo`: −1 al anterior y +1 al nuevo |

**3. Verificación después de cada operación** (estudiante 2021-001, grupo A = 1 y grupo B = 2;
todo dentro de una transacción con `ROLLBACK`):

| Operación | inscritos A | inscritos B | grupos descuadrados |
|---|---:|---:|---:|
| Antes | 2 | 0 | 0 |
| a) Alta en A | 3 | — | **0** |
| b) Cambio de A a B | 2 | 1 | **0** |
| c) Baja de B | — | 0 | **0** |

**4. Experimento d (borrar el estudiante 2022-001).** Primero se borran sus tutorías (`ON DELETE
RESTRICT`) y luego el estudiante. Sus 3 inscripciones (grupos 7, 8 y 17) se borran por
`ON DELETE CASCADE`. **En MariaDB/MySQL las acciones de llave foránea no activan disparadores**, así que
`trg_insc_baja` no se ejecutó y quedaron **3 grupos descuadrados**:

| grupo | inscritos | renglones reales |
|---|---:|---:|
| 7 CS301-A | 2 | 1 |
| 8 CS302-A | 2 | 1 |
| 17 SE301-A | 1 | 0 |

**Corrección:** se agregó `trg_est_baja_ajusta_grupos`, un `BEFORE DELETE ON estudiantes` que, antes
de que la cascada borre las inscripciones, resta a cada grupo cuántas inscripciones tenía ese
estudiante. Al repetir el experimento quedaron **0 grupos descuadrados**.

**Comparación con PostgreSQL:** en PostgreSQL las acciones referenciales sí activan los disparadores
de la tabla hija (se implementan como disparadores internos), así que el mismo experimento no deja
grupos descuadrados y no necesita el disparador adicional. Es la diferencia que reporta el PDF entre
MySQL 9.7 y PostgreSQL 18.
