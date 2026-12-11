-- =====================================================================
-- Ejercicio 4.1. grupos.inscritos mantenido con disparadores.
-- Se ejecuta en la COPIA universidad_copia (la original no se toca: alli
-- grupos.inscritos es la cifra oficial que usa la pregunta 36).
-- Gestor: MariaDB / MySQL.
-- =====================================================================
USE universidad_copia;

-- Vista de control: grupos cuyo "inscritos" no coincide con el conteo real.
CREATE OR REPLACE VIEW grupos_descuadrados AS
SELECT g.id_grupo, g.codigo_asignatura, g.numero_grupo, g.semestre,
       g.inscritos, COUNT(i.id_inscripcion) AS inscripciones_reales
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.codigo_asignatura, g.numero_grupo, g.semestre, g.inscritos
HAVING g.inscritos <> COUNT(i.id_inscripcion);

SELECT '0) ANTES de recalcular: grupos descuadrados' AS paso, COUNT(*) AS grupos FROM grupos_descuadrados;
SELECT * FROM grupos_descuadrados ORDER BY id_grupo;

-- 1) Punto de partida coherente: inscritos = conteo real de inscripciones del grupo.
UPDATE grupos g
SET g.inscritos = (SELECT COUNT(*) FROM inscripciones i WHERE i.id_grupo = g.id_grupo);
SELECT '1) DESPUES de recalcular' AS paso, COUNT(*) AS grupos_descuadrados FROM grupos_descuadrados;

-- 2) Disparadores para alta, baja y cambio de grupo.
DROP TRIGGER IF EXISTS trg_insc_alta;
DROP TRIGGER IF EXISTS trg_insc_baja;
DROP TRIGGER IF EXISTS trg_insc_cambio_grupo;
DROP TRIGGER IF EXISTS trg_est_baja_ajusta_grupos;

DELIMITER //
CREATE TRIGGER trg_insc_alta
AFTER INSERT ON inscripciones
FOR EACH ROW
BEGIN
    UPDATE grupos SET inscritos = inscritos + 1 WHERE id_grupo = NEW.id_grupo;
END//

CREATE TRIGGER trg_insc_baja
AFTER DELETE ON inscripciones
FOR EACH ROW
BEGIN
    UPDATE grupos SET inscritos = inscritos - 1 WHERE id_grupo = OLD.id_grupo;
END//

CREATE TRIGGER trg_insc_cambio_grupo
AFTER UPDATE ON inscripciones
FOR EACH ROW
BEGIN
    IF NOT (OLD.id_grupo <=> NEW.id_grupo) THEN
        UPDATE grupos SET inscritos = inscritos - 1 WHERE id_grupo = OLD.id_grupo;
        UPDATE grupos SET inscritos = inscritos + 1 WHERE id_grupo = NEW.id_grupo;
    END IF;
END//
DELIMITER ;

-- 3) Pruebas de las tres operaciones (cada una verifica que no quede ningun grupo descuadrado).
START TRANSACTION;
SET @grupo_a := (SELECT MIN(id_grupo) FROM grupos);
-- Un estudiante que todavia no este inscrito en el grupo A, y un grupo B donde tampoco este
SET @est := (SELECT MIN(e.matricula) FROM estudiantes e
             WHERE NOT EXISTS (SELECT 1 FROM inscripciones i
                               WHERE i.matricula_estudiante = e.matricula AND i.id_grupo = @grupo_a));
SET @grupo_b := (SELECT MIN(g.id_grupo) FROM grupos g
                 WHERE g.id_grupo <> @grupo_a
                   AND NOT EXISTS (SELECT 1 FROM inscripciones i
                                   WHERE i.matricula_estudiante = @est AND i.id_grupo = g.id_grupo));
SELECT @grupo_a AS grupo_a, @grupo_b AS grupo_b, @est AS estudiante_prueba;
SELECT id_grupo, inscritos FROM grupos WHERE id_grupo IN (@grupo_a, @grupo_b);

INSERT INTO inscripciones (matricula_estudiante, id_grupo, fecha_inscripcion, estado)
VALUES (@est, @grupo_a, '2026-12-10', 'Inscrito');
SELECT 'a) ALTA en el grupo A' AS operacion, (SELECT inscritos FROM grupos WHERE id_grupo=@grupo_a) AS inscritos_a,
       (SELECT COUNT(*) FROM grupos_descuadrados) AS grupos_descuadrados;

UPDATE inscripciones SET id_grupo = @grupo_b
WHERE matricula_estudiante = @est AND id_grupo = @grupo_a;
SELECT 'b) CAMBIO del grupo A al B' AS operacion,
       (SELECT inscritos FROM grupos WHERE id_grupo=@grupo_a) AS inscritos_a,
       (SELECT inscritos FROM grupos WHERE id_grupo=@grupo_b) AS inscritos_b,
       (SELECT COUNT(*) FROM grupos_descuadrados) AS grupos_descuadrados;

DELETE FROM inscripciones WHERE matricula_estudiante = @est AND id_grupo = @grupo_b;
SELECT 'c) BAJA del grupo B' AS operacion, (SELECT inscritos FROM grupos WHERE id_grupo=@grupo_b) AS inscritos_b,
       (SELECT COUNT(*) FROM grupos_descuadrados) AS grupos_descuadrados;
ROLLBACK;

-- 4) Experimento d de la Practica 5.1: borrar el estudiante '2022-001'
--    (primero sus tutorias, que tienen ON DELETE RESTRICT). Sus inscripciones se borran
--    por ON DELETE CASCADE... y en MariaDB/MySQL el borrado en cascada NO activa trg_insc_baja.
START TRANSACTION;
SELECT 'd) ANTES' AS paso, i.id_grupo, g.inscritos
FROM inscripciones i JOIN grupos g ON g.id_grupo = i.id_grupo
WHERE i.matricula_estudiante = '2022-001' ORDER BY i.id_grupo;
DELETE FROM tutorias    WHERE matricula_estudiante = '2022-001';
DELETE FROM estudiantes WHERE matricula = '2022-001';
SELECT 'd) DESPUES, SIN corregir: grupos descuadrados' AS paso, COUNT(*) AS grupos FROM grupos_descuadrados;
SELECT * FROM grupos_descuadrados ORDER BY id_grupo;
ROLLBACK;

-- 5) Solucion: un disparador BEFORE DELETE en estudiantes descuenta sus inscripciones
--    ANTES de que la cascada las borre (la cascada no avisa, pero el borrado del estudiante si).
DELIMITER //
CREATE TRIGGER trg_est_baja_ajusta_grupos
BEFORE DELETE ON estudiantes
FOR EACH ROW
BEGIN
    UPDATE grupos g
    JOIN (SELECT id_grupo, COUNT(*) AS n
          FROM inscripciones
          WHERE matricula_estudiante = OLD.matricula
          GROUP BY id_grupo) x ON x.id_grupo = g.id_grupo
    SET g.inscritos = g.inscritos - x.n;
END//
DELIMITER ;

START TRANSACTION;
DELETE FROM tutorias    WHERE matricula_estudiante = '2022-001';
DELETE FROM estudiantes WHERE matricula = '2022-001';
SELECT 'd) DESPUES, CON trg_est_baja_ajusta_grupos: grupos descuadrados' AS paso, COUNT(*) AS grupos
FROM grupos_descuadrados;
ROLLBACK;
