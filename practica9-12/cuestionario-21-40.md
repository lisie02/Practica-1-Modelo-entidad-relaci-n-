# Ejercicio 3.2. Preguntas 21 a 40 de `universidad_avanzada`

- Sentencias: [`cuestionario-21-40.sql`](cuestionario-21-40.sql).
- Datos: `universidad/DDL_MySQL.sql` + `universidad/DML_ANSISQL.sql`, **revisados 2026-10-27 (semestre 2027-1)**.
- Gestor: MariaDB 11.4. Cómo ejecutarlo:
  `docker compose --profile universidad up --abort-on-container-exit --exit-code-from universidad-runner mariadb universidad-runner`
- Salida completa: [`evidencias/3.2-4.1-universidad.txt`](evidencias/3.2-4.1-universidad.txt).

**Regla aplicada:** cuando la pregunta pide «el más» o «la más», la consulta compara contra el
máximo (`= (SELECT MAX(...))` o un `WITH` con el conteo) y devuelve **todos los empatados**. Las
versiones de la Práctica 5.1 de las preguntas 31, 32 y 40 usaban `ORDER BY … LIMIT 1`; se reescribieron.
La 36 usa `grupos.inscritos`, la cifra oficial de control escolar.

| # | Pregunta | Respuesta (datos 2027-1) |
|---|---|---|
| 21 | Profesores con su departamento | 15 filas (p. ej. Ana García Martínez – Ciencias de la Computación; Patricia Hernández Cruz – Inteligencia Artificial) |
| 22 | Estudiantes inscritos en asignaturas de Ciencias de la Computación | **7** |
| 23 | Asignaturas con sus prerequisitos | 19 filas (Estructuras de Datos ← Introducción a la Programación, …, Business Intelligence ← Sistemas de Información) |
| 24 | Profesores TIT que imparten grupos en 2024-1 | **6** |
| 25 | Estudiantes con tutor del departamento de Matemáticas | **2** |
| 26 | Profesor con el salario más alto | **Patricia Hernández Cruz** (60,000.00), sin empate |
| 27 | Profesores que ganan más que el promedio | **6** |
| 28 | Estudiante con el promedio más alto | **Carmen Flores Vega** (9.50), sin empate |
| 29 | Asignaturas con más créditos totales que el promedio | **6** |
| 30 | Departamento con mayor presupuesto | **Inteligencia Artificial** (600,000.00) |
| 31 | Departamento con más profesores | **Ciencias de la Computación, 3** (sin empate) |
| 32 | Profesor con más grupos en 2024-1 | **Ana García Martínez, 4**. Sin empate: en la revisión 2027-1, CS102-B pasó de P008 a P001 |
| 33 | Tutores con más de 2 estudiantes | **P001 Ana García Martínez, 3** |
| 34 | Promedio de calificación final de aprobados | **8.884286** (8.8843) |
| 35 | Asignaturas por nivel | Básico 4, Intermedio 8, Avanzado 7, Especialización 2 |
| 36 | Grupos al límite o con sobrecupo (`inscritos >= cupo`) | **2**: CS101-B (40/40, en su cupo) y MA101-B (46/45, sobrecupo) |
| 37 | Asignaturas sin prerequisitos | **6** |
| 38 | Profesores sin grupos en 2024-1 | **1** (P008, Roberto Silva Moreno, que perdió CS102-B en la revisión) |
| 39 | Estudiantes con promedio superior al general | **8** |
| 40 | Asignatura con más inscripciones en 2024-1 | **CS102 Estructuras de Datos, 3** (grupos A: 2 y B: 1), sin empate |

**Diferencias con la Práctica 5.1:** las respuestas 32, 36 y 38 cambiaron por la revisión 2027-1 de
los datos (los comentarios del DML lo explican). Por eso se volvieron a ejecutar todas las consultas
en lugar de copiar los resultados anteriores.
