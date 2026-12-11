-- =====================================================================
-- Ejercicio 3.2. Preguntas 21 a 40 del cuestionario de la Practica 5.1
-- Base: universidad_avanzada (archivos revisados para 2027-1), gestor MariaDB/MySQL.
-- Regla: cuando la pregunta pide "el mas" o "la mas", la consulta devuelve TODOS los
-- empatados (se compara contra el maximo), nunca ORDER BY ... LIMIT 1.
-- =====================================================================
USE universidad_avanzada;

-- 21. Lista el nombre completo de todos los profesores con su departamento
SELECT CONCAT(p.nombre, ' ', p.apellido) AS profesor, d.nombre AS departamento
FROM profesores p
LEFT JOIN departamentos d ON d.id_departamento = p.id_departamento
ORDER BY p.apellido, p.nombre;

-- 22. ¿Cuántos estudiantes están inscritos en asignaturas del departamento 'Ciencias de la Computación'?
SELECT COUNT(DISTINCT i.matricula_estudiante) AS total_estudiantes
FROM inscripciones i
JOIN grupos g        ON g.id_grupo = i.id_grupo
JOIN asignaturas a   ON a.codigo = g.codigo_asignatura
JOIN departamentos d ON d.id_departamento = a.id_departamento
WHERE d.nombre = 'Ciencias de la Computación';

-- 23. Muestra todas las asignaturas con sus prerequisitos (nombre de ambas)
SELECT a.nombre AS asignatura, pr.nombre AS prerequisito
FROM prerequisitos r
JOIN asignaturas a  ON a.codigo  = r.asignatura
JOIN asignaturas pr ON pr.codigo = r.prerequisito
ORDER BY a.codigo, pr.codigo;

-- 24. ¿Cuántos profesores de categoría 'TIT' imparten grupos en semestre 2024-1?
SELECT COUNT(DISTINCT p.DNI) AS total_profesores
FROM profesores p
JOIN grupos g ON g.dni_profesor = p.DNI
WHERE p.categoria = 'TIT' AND g.semestre = '2024-1';

-- 25. ¿Cuántos estudiantes tienen como tutor a un profesor del departamento 'Matemáticas'?
SELECT COUNT(*) AS total_estudiantes
FROM estudiantes e
JOIN profesores p    ON p.DNI = e.tutor_dni
JOIN departamentos d ON d.id_departamento = p.id_departamento
WHERE d.nombre = 'Matemáticas';

-- 26. ¿Cuál es el nombre del profesor con el salario más alto? (con empates)
SELECT CONCAT(nombre, ' ', apellido) AS profesor, salario
FROM profesores
WHERE salario = (SELECT MAX(salario) FROM profesores);

-- 27. ¿Cuántos profesores ganan más que el salario promedio?
SELECT COUNT(*) AS total_profesores
FROM profesores
WHERE salario > (SELECT AVG(salario) FROM profesores);

-- 28. ¿Cuál es el nombre del estudiante con el promedio más alto? (con empates)
SELECT CONCAT(nombre, ' ', apellido) AS estudiante, promedio
FROM estudiantes
WHERE promedio = (SELECT MAX(promedio) FROM estudiantes);

-- 29. ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?
SELECT COUNT(*) AS total_asignaturas
FROM asignaturas
WHERE (creditos_teoria + creditos_practica) >
      (SELECT AVG(creditos_teoria + creditos_practica) FROM asignaturas);

-- 30. ¿Qué departamento tiene el mayor presupuesto? (nombre, con empates)
SELECT nombre, presupuesto
FROM departamentos
WHERE presupuesto = (SELECT MAX(presupuesto) FROM departamentos);

-- 31. ¿Qué departamento tiene más profesores? (nombre y cantidad, con empates)
--     La version de la Practica 5.1 usaba ORDER BY ... LIMIT 1: si dos departamentos
--     empatan, solo mostraba uno.
WITH conteo AS (
    SELECT d.id_departamento, d.nombre, COUNT(p.DNI) AS cantidad_profesores
    FROM departamentos d
    JOIN profesores p ON p.id_departamento = d.id_departamento
    GROUP BY d.id_departamento, d.nombre
)
SELECT nombre, cantidad_profesores
FROM conteo
WHERE cantidad_profesores = (SELECT MAX(cantidad_profesores) FROM conteo)
ORDER BY nombre;

-- 32. ¿Qué profesor imparte más grupos en semestre 2024-1? (nombre completo, con empates)
WITH grupos_por_profesor AS (
    SELECT p.DNI, CONCAT(p.nombre, ' ', p.apellido) AS profesor, COUNT(*) AS grupos
    FROM profesores p
    JOIN grupos g ON g.dni_profesor = p.DNI
    WHERE g.semestre = '2024-1'
    GROUP BY p.DNI, p.nombre, p.apellido
)
SELECT profesor, grupos
FROM grupos_por_profesor
WHERE grupos = (SELECT MAX(grupos) FROM grupos_por_profesor)
ORDER BY profesor;

-- 33. ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)
SELECT p.DNI, CONCAT(p.nombre, ' ', p.apellido) AS tutor, COUNT(*) AS estudiantes
FROM profesores p
JOIN estudiantes e ON e.tutor_dni = p.DNI
GROUP BY p.DNI, p.nombre, p.apellido
HAVING COUNT(*) > 2
ORDER BY estudiantes DESC, tutor;

-- 34. ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?
SELECT AVG(calificacion_final) AS promedio_aprobados,
       ROUND(AVG(calificacion_final), 4) AS promedio_redondeado
FROM inscripciones
WHERE estado = 'Aprobado' AND calificacion_final IS NOT NULL;

-- 35. ¿Cuántas asignaturas hay por cada nivel? (Básico, Intermedio, Avanzado, Especialización)
SELECT nivel, COUNT(*) AS cantidad
FROM asignaturas
GROUP BY nivel
ORDER BY FIELD(nivel, 'Básico', 'Intermedio', 'Avanzado', 'Especialización');

-- 36. ¿Cuántos grupos están al límite o sobrecupo (inscritos >= cupo)?
--     grupos.inscritos es la cifra oficial de control escolar: se usa esa columna.
SELECT COUNT(*) AS grupos_al_limite_o_sobrecupo
FROM grupos
WHERE inscritos >= cupo;
-- Detalle para comprobar:
SELECT codigo_asignatura, numero_grupo, semestre, inscritos, cupo
FROM grupos
WHERE inscritos >= cupo
ORDER BY codigo_asignatura, numero_grupo;

-- 37. ¿Cuántas asignaturas NO tienen prerequisitos?
SELECT COUNT(*) AS asignaturas_sin_prerequisitos
FROM asignaturas a
WHERE NOT EXISTS (SELECT 1 FROM prerequisitos r WHERE r.asignatura = a.codigo);

-- 38. ¿Cuántos profesores NO imparten grupos en el semestre 2024-1?
SELECT COUNT(*) AS profesores_sin_grupos
FROM profesores p
WHERE NOT EXISTS (SELECT 1 FROM grupos g
                  WHERE g.dni_profesor = p.DNI AND g.semestre = '2024-1');

-- 39. ¿Cuántos estudiantes tienen promedio superior al promedio general?
SELECT COUNT(*) AS estudiantes_superior_promedio
FROM estudiantes
WHERE promedio > (SELECT AVG(promedio) FROM estudiantes);

-- 40. ¿Cuál es la asignatura más popular (más inscripciones) en semestre 2024-1? (con empates)
--     Cuenta renglones de inscripciones (no grupos.inscritos).
WITH inscripciones_por_asignatura AS (
    SELECT a.codigo, a.nombre, COUNT(*) AS inscripciones
    FROM asignaturas a
    JOIN grupos g        ON g.codigo_asignatura = a.codigo
    JOIN inscripciones i ON i.id_grupo = g.id_grupo
    WHERE g.semestre = '2024-1'
    GROUP BY a.codigo, a.nombre
)
SELECT codigo, nombre, inscripciones
FROM inscripciones_por_asignatura
WHERE inscripciones = (SELECT MAX(inscripciones) FROM inscripciones_por_asignatura)
ORDER BY codigo;
