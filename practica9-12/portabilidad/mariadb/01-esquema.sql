-- Ejercicio 2.3. Esquema de EcoData llevado a MariaDB (11.x / 10.11) o MySQL 8.
-- Equivale a las migraciones 001, 004, 005 y 008 de PostgreSQL (tablas del dominio,
-- restricciones de dominio y acciones referenciales). Los cambios estan en portabilidad.md.
DROP DATABASE IF EXISTS ecodata;
CREATE DATABASE ecodata CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ecodata;

CREATE TABLE categoria (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    descripcion TEXT,
    CONSTRAINT chk_categoria_nombre_no_vacio CHECK (TRIM(nombre) <> '')
);

CREATE TABLE pais (
    id_pais INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    CONSTRAINT chk_pais_nombre_no_vacio CHECK (TRIM(nombre) <> '')
);

CREATE TABLE material (
    id_material INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    descripcion TEXT,
    tipo VARCHAR(100),
    reciclable BOOLEAN,
    CONSTRAINT chk_material_nombre_no_vacio CHECK (TRIM(nombre) <> ''),
    CONSTRAINT uq_material_nombre UNIQUE (nombre)
);

CREATE TABLE fuente (
    id_fuente INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    tipo VARCHAR(100),
    url VARCHAR(255),
    fecha_consulta DATE DEFAULT (CURRENT_DATE),
    CONSTRAINT chk_fuente_nombre_no_vacio CHECK (TRIM(nombre) <> ''),
    CONSTRAINT uq_fuente_url UNIQUE (url),
    CONSTRAINT chk_fuente_url_formato CHECK (url IS NULL OR url REGEXP '^https?://[^[:space:]]+$')
);

CREATE TABLE producto (
    id_producto INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    marca VARCHAR(100),
    precio_aproximado DECIMAL(10,2),
    vida_util VARCHAR(100),
    id_categoria INT NOT NULL,
    id_pais INT,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_producto_nombre_no_vacio CHECK (TRIM(nombre) <> ''),
    CONSTRAINT chk_producto_precio_no_negativo CHECK (precio_aproximado >= 0),
    CONSTRAINT uq_producto_nombre_categoria UNIQUE (nombre, id_categoria),
    CONSTRAINT producto_id_categoria_fkey FOREIGN KEY (id_categoria)
        REFERENCES categoria(id_categoria) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT producto_id_pais_fkey FOREIGN KEY (id_pais)
        REFERENCES pais(id_pais) ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE TABLE producto_reutilizable (
    id_producto INT PRIMARY KEY,
    numero_reutilizaciones INT,
    requiere_mantenimiento BOOLEAN,
    CONSTRAINT chk_reutilizaciones_no_negativas CHECK (numero_reutilizaciones >= 0),
    FOREIGN KEY (id_producto) REFERENCES producto(id_producto)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE producto_desechable (
    id_producto INT PRIMARY KEY,
    tiempo_descomposicion_anios INT,
    genera_residuos BOOLEAN,
    CONSTRAINT chk_descomposicion_no_negativa CHECK (tiempo_descomposicion_anios >= 0),
    FOREIGN KEY (id_producto) REFERENCES producto(id_producto)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE producto_material (
    id_producto INT NOT NULL,
    id_material INT NOT NULL,
    PRIMARY KEY (id_producto, id_material),
    FOREIGN KEY (id_producto) REFERENCES producto(id_producto)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (id_material) REFERENCES material(id_material)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE impacto_ambiental (
    id_impacto INT AUTO_INCREMENT PRIMARY KEY,
    id_producto INT NOT NULL,
    id_fuente INT NOT NULL,
    consumo_agua DECIMAL(12,2),
    consumo_energia DECIMAL(12,2),
    emisiones_co2 DECIMAL(12,6),
    residuos_generados DECIMAL(12,2),
    nivel_impacto VARCHAR(50),
    fecha_dato DATE,
    CONSTRAINT chk_impacto_agua_no_negativo CHECK (consumo_agua >= 0),
    CONSTRAINT chk_impacto_energia_no_negativo CHECK (consumo_energia >= 0),
    CONSTRAINT chk_impacto_co2_no_negativo CHECK (emisiones_co2 >= 0),
    CONSTRAINT chk_impacto_residuos_no_negativo CHECK (residuos_generados >= 0),
    CONSTRAINT chk_impacto_nivel_valido CHECK (nivel_impacto IN
        ('Bajo (caso nacional)', 'Medio (caso nacional)', 'Alto (caso nacional)')),
    CONSTRAINT chk_nivel_requiere_emisiones CHECK (nivel_impacto IS NULL OR emisiones_co2 IS NOT NULL),
    CONSTRAINT impacto_ambiental_id_fuente_fkey FOREIGN KEY (id_fuente)
        REFERENCES fuente(id_fuente) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT impacto_ambiental_id_producto_fkey FOREIGN KEY (id_producto)
        REFERENCES producto(id_producto) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Jerarquia ISA disjunta. En PostgreSQL es UNA funcion PL/pgSQL usada por dos
-- disparadores; en MariaDB no hay funciones de disparador: el cuerpo va en cada uno.
DELIMITER //
CREATE TRIGGER trg_disyuncion_reutilizable
BEFORE INSERT ON producto_reutilizable
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM producto_desechable WHERE id_producto = NEW.id_producto) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El producto ya esta registrado como desechable';
    END IF;
END//

CREATE TRIGGER trg_disyuncion_desechable
BEFORE INSERT ON producto_desechable
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM producto_reutilizable WHERE id_producto = NEW.id_producto) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El producto ya esta registrado como reutilizable';
    END IF;
END//
DELIMITER ;
