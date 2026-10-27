-- ============================================================
-- BASE DE DATOS I - EXAMEN PARCIAL N° 2
-- Sistema Académico del Instituto
-- Integrantes: Gonzalo Tapia, Leandro Licata,
--              Federico Cabrera, Gustavo Di Paola
-- Motor: MySQL 8.0+
--
-- Script autocontenido: crea la base, la puebla con datos de
-- prueba, define vistas, usuarios y permisos, y ejecuta las
-- transacciones y consultas de ejemplo. En MySQL Workbench se
-- ejecuta completo con el rayo (Ctrl+Shift+Enter) usando una
-- cuenta con privilegios de administrador (por ejemplo root).
-- Puede ejecutarse varias veces: siempre parte de una base limpia.
-- ============================================================

-- Workbench activa por defecto el "safe update mode", que bloquea
-- UPDATE/DELETE cuyo WHERE no usa una clave (Error 1175).
SET SQL_SAFE_UPDATES = 0;

-- ============================================================
-- PARTE 1 - DDL: BASE DE DATOS Y TABLAS
-- ============================================================

DROP DATABASE IF EXISTS sistema_academico;
CREATE DATABASE sistema_academico
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE sistema_academico;

CREATE TABLE carrera (
    id_carrera    SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre        VARCHAR(120) NOT NULL UNIQUE,
    duracion      TINYINT UNSIGNED NOT NULL,          -- en años
    plan_estudios VARCHAR(40)  NOT NULL,              -- resolución del plan
    CONSTRAINT chk_carrera_duracion CHECK (duracion BETWEEN 1 AND 6)
) ENGINE=InnoDB;

CREATE TABLE alumno (
    legajo      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    dni         VARCHAR(10)  NOT NULL UNIQUE,
    apellido    VARCHAR(80)  NOT NULL,
    nombre      VARCHAR(80)  NOT NULL,
    fecha_nac   DATE         NOT NULL,
    direccion   VARCHAR(150) NULL,
    telefono    VARCHAR(30)  NULL,
    email       VARCHAR(120) NOT NULL UNIQUE,
    id_carrera  SMALLINT UNSIGNED NOT NULL,
    INDEX idx_alumno_apellido (apellido, nombre),
    CONSTRAINT fk_alumno_carrera
        FOREIGN KEY (id_carrera) REFERENCES carrera(id_carrera)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT = 1001;

CREATE TABLE materia (
    id_materia    SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre        VARCHAR(120) NOT NULL UNIQUE,
    carga_horaria TINYINT UNSIGNED NOT NULL,          -- horas cátedra semanales
    CONSTRAINT chk_materia_carga CHECK (carga_horaria BETWEEN 1 AND 12)
) ENGINE=InnoDB;

-- Tabla asociativa CARRERA <-> MATERIA (N:M). En el primer parcial
-- cada materia pertenecía a una sola carrera, pero el instituto
-- tiene un tronco común de 1.er año compartido por tres carreras.
CREATE TABLE plan_materia (
    id_carrera    SMALLINT UNSIGNED NOT NULL,
    id_materia    SMALLINT UNSIGNED NOT NULL,
    anio_cursado  TINYINT UNSIGNED NOT NULL,
    PRIMARY KEY (id_carrera, id_materia),
    CONSTRAINT chk_plan_anio CHECK (anio_cursado BETWEEN 1 AND 6),
    CONSTRAINT fk_plan_carrera
        FOREIGN KEY (id_carrera) REFERENCES carrera(id_carrera)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_plan_materia
        FOREIGN KEY (id_materia) REFERENCES materia(id_materia)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE docente (
    id_docente  SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    dni         VARCHAR(10)  NOT NULL UNIQUE,
    apellido    VARCHAR(80)  NOT NULL,
    nombre      VARCHAR(80)  NOT NULL,
    titulo      VARCHAR(120) NOT NULL,
    telefono    VARCHAR(30)  NULL,
    email       VARCHAR(120) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE periodo_lectivo (
    id_periodo   SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    anio         SMALLINT UNSIGNED NOT NULL,
    cuatrimestre ENUM('PRIMERO','SEGUNDO','ANUAL') NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin    DATE NOT NULL,
    UNIQUE KEY uq_periodo (anio, cuatrimestre),
    CONSTRAINT chk_periodo_fechas CHECK (fecha_fin > fecha_inicio)
) ENGINE=InnoDB;

-- Relación ternaria DICTA: qué docente dicta qué materia en qué período.
CREATE TABLE dictado (
    id_docente  SMALLINT UNSIGNED NOT NULL,
    id_materia  SMALLINT UNSIGNED NOT NULL,
    id_periodo  SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (id_docente, id_materia, id_periodo),
    CONSTRAINT fk_dictado_docente
        FOREIGN KEY (id_docente) REFERENCES docente(id_docente)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_dictado_materia
        FOREIGN KEY (id_materia) REFERENCES materia(id_materia)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_dictado_periodo
        FOREIGN KEY (id_periodo) REFERENCES periodo_lectivo(id_periodo)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Relación ternaria INSCRIBE con sus atributos propios.
CREATE TABLE inscripcion (
    id_inscripcion INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    legajo         INT UNSIGNED NOT NULL,
    id_materia     SMALLINT UNSIGNED NOT NULL,
    id_periodo     SMALLINT UNSIGNED NOT NULL,
    fecha_insc     DATE NOT NULL,
    condicion      ENUM('CURSANDO','REGULAR','PROMOCIONADO','LIBRE','APROBADO')
                   NOT NULL DEFAULT 'CURSANDO',
    nota           DECIMAL(4,2) NULL,
    UNIQUE KEY uq_inscripcion (legajo, id_materia, id_periodo),
    CONSTRAINT chk_inscripcion_nota CHECK (nota IS NULL OR nota BETWEEN 1 AND 10),
    CONSTRAINT fk_inscripcion_alumno
        FOREIGN KEY (legajo) REFERENCES alumno(legajo)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_inscripcion_materia
        FOREIGN KEY (id_materia) REFERENCES materia(id_materia)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_inscripcion_periodo
        FOREIGN KEY (id_periodo) REFERENCES periodo_lectivo(id_periodo)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- PARTE 2 - DML: CARGA INICIAL DE DATOS (datos ficticios)
-- ============================================================

INSERT INTO carrera (nombre, duracion, plan_estudios) VALUES
('Tecnicatura Superior en Desarrollo de Software', 3, 'Res. 1234/2023'),
('Tecnicatura Superior en Redes y Ciberseguridad', 3, 'Res. 1235/2023'),
('Tecnicatura Superior en Ciencia de Datos e IA',  3, 'Res. 1236/2023');

INSERT INTO materia (nombre, carga_horaria) VALUES
('Programación I', 6),                 -- 1
('Base de Datos I', 4),                -- 2
('Matemática', 4),                     -- 3
('Inglés Técnico I', 3),               -- 4
('Sistemas Operativos', 4),            -- 5
('Práctica Profesionalizante I', 6),   -- 6
('Programación II', 6),                -- 7
('Redes de Datos II', 5),              -- 8
('Estadística y Probabilidad', 5),     -- 9
('Base de Datos II', 4);               -- 10

-- Tronco común de 1.er año (materias 1 a 6) para las tres carreras.
INSERT INTO plan_materia (id_carrera, id_materia, anio_cursado)
SELECT c.id_carrera, m.id_materia, 1
FROM carrera AS c
CROSS JOIN materia AS m
WHERE m.id_materia BETWEEN 1 AND 6;

INSERT INTO plan_materia (id_carrera, id_materia, anio_cursado) VALUES
(1, 7, 2), (1, 10, 2),   -- Desarrollo de Software
(2, 8, 2),               -- Redes y Ciberseguridad
(3, 9, 2), (3, 10, 2);   -- Ciencia de Datos e IA

INSERT INTO docente (dni, apellido, nombre, titulo, telefono, email) VALUES
('20111222', 'Romero',   'Silvina',  'Ingeniera en Sistemas',        '261-4100100', 'sromero@instituto.edu.ar'),
('21333444', 'Quiroga',  'Martín',   'Licenciado en Informática',    '261-4100200', 'mquiroga@instituto.edu.ar'),
('22555666', 'Ferreyra', 'Laura',    'Profesora de Matemática',      NULL,          'lferreyra@instituto.edu.ar'),
('23777888', 'Ortiz',    'Pablo',    'Traductor Público de Inglés',  '261-4100400', 'portiz@instituto.edu.ar'),
('24999000', 'Videla',   'Carolina', 'Ingeniera en Telecomunicaciones', '261-4100500', 'cvidela@instituto.edu.ar');

INSERT INTO periodo_lectivo (anio, cuatrimestre, fecha_inicio, fecha_fin) VALUES
(2025, 'PRIMERO', '2025-03-10', '2025-07-04'),
(2025, 'SEGUNDO', '2025-08-04', '2025-11-28'),
(2026, 'PRIMERO', '2026-03-09', '2026-07-03'),
(2026, 'SEGUNDO', '2026-08-03', '2026-11-27');

INSERT INTO dictado (id_docente, id_materia, id_periodo) VALUES
(1, 1, 1), (2, 2, 1), (3, 3, 1), (4, 4, 1),
(1, 5, 2), (2, 6, 2), (1, 7, 2),
(1, 1, 3), (2, 2, 3), (3, 3, 3), (4, 4, 3), (5, 8, 3),
(5, 5, 4), (2, 6, 4), (1, 7, 4), (2, 10, 4), (3, 9, 4),
(1, 2, 4);  -- Base de Datos I tiene dos docentes en 2026-2

INSERT INTO alumno (dni, apellido, nombre, fecha_nac, direccion, telefono, email, id_carrera) VALUES
('44100200', 'Aguirre',   'Camila',   '2004-05-12', 'San Martín 1200, Godoy Cruz', '261-5000001', 'camila.aguirre@mail.com',   1),
('44300400', 'Benítez',   'Tomás',    '2003-11-02', 'Perú 455, Ciudad',            NULL,          'tomas.benitez@mail.com',    1),
('45500600', 'Castro',    'Valentina','2005-01-23', 'Belgrano 89, Las Heras',      '261-5000003', 'vale.castro@mail.com',      2),
('43700800', 'Domínguez', 'Lucas',    '2002-07-30', 'Mitre 1500, Maipú',           '261-5000004', 'lucas.dominguez@mail.com',  2),
('46900100', 'Escudero',  'Sofía',    '2006-03-14', 'Lavalle 300, Guaymallén',     NULL,          'sofia.escudero@mail.com',   3),
('44200300', 'Fernández', 'Mateo',    '2004-09-08', 'Rivadavia 77, Godoy Cruz',    '261-5000006', 'mateo.fernandez@mail.com',  3),
('45400500', 'Giménez',   'Julieta',  '2005-12-01', 'Colón 650, Ciudad',           '261-5000007', 'juli.gimenez@mail.com',     1),
('46600700', 'Herrera',   'Nicolás',  '2006-06-19', 'Sarmiento 210, Luján',        NULL,          'nico.herrera@mail.com',     2);

-- Inscripciones 2025 (cursada cerrada) y 2026 (en curso).
INSERT INTO inscripcion (legajo, id_materia, id_periodo, fecha_insc, condicion, nota) VALUES
(1001, 1, 1, '2025-03-01', 'PROMOCIONADO', 9.00),
(1001, 2, 1, '2025-03-01', 'APROBADO',     8.00),
(1001, 3, 1, '2025-03-01', 'REGULAR',      6.50),
(1001, 5, 2, '2025-07-28', 'APROBADO',     7.00),
(1001, 7, 2, '2025-07-28', 'PROMOCIONADO', 9.50),
(1002, 1, 1, '2025-03-02', 'LIBRE',        NULL),
(1002, 2, 1, '2025-03-02', 'REGULAR',      6.00),
(1002, 4, 1, '2025-03-02', 'APROBADO',     7.50),
(1003, 1, 1, '2025-03-03', 'APROBADO',     8.00),
(1003, 3, 1, '2025-03-03', 'APROBADO',     7.00),
(1003, 6, 2, '2025-07-29', 'PROMOCIONADO', 8.50),
(1004, 2, 1, '2025-03-03', 'LIBRE',        NULL),
(1004, 4, 1, '2025-03-03', 'APROBADO',     6.00),
(1006, 1, 1, '2025-03-04', 'REGULAR',      6.00),
(1006, 3, 1, '2025-03-04', 'APROBADO',     9.00),
-- 2026
(1002, 1, 3, '2026-03-01', 'APROBADO',     7.00),  -- recursa Programación I
(1004, 2, 3, '2026-03-01', 'REGULAR',      6.50),  -- recursa Base de Datos I
(1004, 8, 3, '2026-03-01', 'REGULAR',      8.00),
(1005, 1, 3, '2026-03-02', 'PROMOCIONADO', 9.00),
(1005, 2, 3, '2026-03-02', 'APROBADO',     8.50),
(1005, 3, 3, '2026-03-02', 'REGULAR',      6.00),
(1007, 1, 3, '2026-03-02', 'APROBADO',     7.50),
(1007, 4, 3, '2026-03-02', 'PROMOCIONADO', 9.00),
(1008, 1, 3, '2026-03-03', 'LIBRE',        NULL),
(1008, 3, 3, '2026-03-03', 'REGULAR',      6.00),
(1005, 6, 4, '2026-07-27', 'CURSANDO',     NULL),
(1007, 5, 4, '2026-07-27', 'CURSANDO',     NULL),
(1008, 5, 4, '2026-07-28', 'CURSANDO',     NULL),
(1003, 9, 4, '2026-07-28', 'CURSANDO',     NULL),
(1001, 10, 4, '2026-07-28', 'CURSANDO',    NULL);

-- ============================================================
-- PARTE 3 - VISTAS (nivel externo de la arquitectura ANSI/SPARC)
-- ============================================================

-- Oferta académica pública: qué materia dicta cada docente por período.
CREATE VIEW vw_oferta_academica AS
SELECT
    CONCAT(p.anio, ' - ', p.cuatrimestre)    AS periodo,
    m.nombre                                 AS materia,
    m.carga_horaria,
    CONCAT(d.apellido, ', ', d.nombre)       AS docente
FROM dictado AS dc
INNER JOIN materia         AS m ON m.id_materia = dc.id_materia
INNER JOIN docente         AS d ON d.id_docente = dc.id_docente
INNER JOIN periodo_lectivo AS p ON p.id_periodo = dc.id_periodo;

-- Rendimiento por alumno con atributos derivados (para directivos).
CREATE VIEW vw_rendimiento_alumno AS
SELECT
    a.legajo,
    CONCAT(a.apellido, ', ', a.nombre)                         AS alumno,
    c.nombre                                                   AS carrera,
    TIMESTAMPDIFF(YEAR, a.fecha_nac, CURDATE())                AS edad,
    COUNT(i.id_inscripcion)                                    AS inscripciones,
    SUM(i.condicion IN ('APROBADO','PROMOCIONADO'))            AS aprobadas,
    ROUND(AVG(CASE WHEN i.condicion IN ('APROBADO','PROMOCIONADO')
                   THEN i.nota END), 2)                        AS promedio_aprobadas
FROM alumno AS a
INNER JOIN carrera     AS c ON c.id_carrera = a.id_carrera
LEFT  JOIN inscripcion AS i ON i.legajo = a.legajo
GROUP BY a.legajo, a.apellido, a.nombre, c.nombre, a.fecha_nac;

-- ============================================================
-- PARTE 4 - DCL: ROLES, USUARIOS Y PERMISOS
-- Los perfiles salen de los usuarios del sistema definidos en el
-- primer parcial (Unidad II). Contraseñas solo de uso académico.
-- ============================================================

DROP USER IF EXISTS
    'gonzalo_tapia'@'localhost', 'leandro_licata'@'localhost',
    'federico_cabrera'@'localhost', 'gustavo_di_paola'@'localhost',
    'consulta_publica'@'%', 'app_python'@'localhost';
DROP ROLE IF EXISTS
    'rol_propietario', 'rol_administrativo', 'rol_docente',
    'rol_directivo', 'rol_publico';

CREATE ROLE 'rol_propietario', 'rol_administrativo', 'rol_docente',
            'rol_directivo', 'rol_publico';

-- Propietario: control total sobre la base.
GRANT ALL PRIVILEGES ON sistema_academico.* TO 'rol_propietario';

-- Personal administrativo: lectura y escritura de todos los datos.
GRANT SELECT, INSERT, UPDATE, DELETE
    ON sistema_academico.* TO 'rol_administrativo';

-- Docente: consulta datos y solo puede cargar condición y nota.
GRANT SELECT ON sistema_academico.alumno          TO 'rol_docente';
GRANT SELECT ON sistema_academico.materia         TO 'rol_docente';
GRANT SELECT ON sistema_academico.periodo_lectivo TO 'rol_docente';
GRANT SELECT ON sistema_academico.dictado         TO 'rol_docente';
GRANT SELECT, UPDATE (condicion, nota)
    ON sistema_academico.inscripcion TO 'rol_docente';

-- Directivo: solo reportes (vistas).
GRANT SELECT ON sistema_academico.vw_rendimiento_alumno TO 'rol_directivo';
GRANT SELECT ON sistema_academico.vw_oferta_academica   TO 'rol_directivo';

-- Público (alumnos e ingresantes): permisos mínimos.
GRANT SELECT ON sistema_academico.vw_oferta_academica TO 'rol_publico';

CREATE USER 'gonzalo_tapia'@'localhost'    IDENTIFIED BY 'BDI_Gonzalo_2026!';
CREATE USER 'leandro_licata'@'localhost'   IDENTIFIED BY 'BDI_Leandro_2026!';
CREATE USER 'federico_cabrera'@'localhost' IDENTIFIED BY 'BDI_Federico_2026!';
CREATE USER 'gustavo_di_paola'@'localhost' IDENTIFIED BY 'BDI_Gustavo_2026!';
CREATE USER 'consulta_publica'@'%'         IDENTIFIED BY 'BDI_Publica_2026!';
CREATE USER 'app_python'@'localhost'       IDENTIFIED BY 'BDI_App_2026!';

GRANT 'rol_propietario'    TO 'gonzalo_tapia'@'localhost';
GRANT 'rol_administrativo' TO 'leandro_licata'@'localhost';
GRANT 'rol_docente'        TO 'federico_cabrera'@'localhost';
GRANT 'rol_directivo'      TO 'gustavo_di_paola'@'localhost';
GRANT 'rol_publico'        TO 'consulta_publica'@'%';
GRANT 'rol_administrativo' TO 'app_python'@'localhost';

SET DEFAULT ROLE ALL TO
    'gonzalo_tapia'@'localhost', 'leandro_licata'@'localhost',
    'federico_cabrera'@'localhost', 'gustavo_di_paola'@'localhost',
    'consulta_publica'@'%', 'app_python'@'localhost';

-- ============================================================
-- PARTE 5 - TRANSACCIONES (COMMIT y ROLLBACK)
-- ============================================================

-- 5.1 Alta de un ingresante con todas las materias de 1.er año de
-- su carrera en el período actual. Si alguna sentencia fallara no
-- debe quedar un alumno sin inscripciones: todo o nada -> COMMIT.
-- Usa funciones nativas: TRIM, UPPER, LEFT, SUBSTRING, LOWER, CONCAT,
-- CURDATE y LAST_INSERT_ID (el apellido llega mal cargado del formulario).
START TRANSACTION;

SET @apellido = TRIM('  ibáñez ');

INSERT INTO alumno (dni, apellido, nombre, fecha_nac, email, id_carrera)
VALUES ('47123456',
        CONCAT(UPPER(LEFT(@apellido, 1)), SUBSTRING(@apellido, 2)),
        'Martina', '2007-02-10',
        LOWER(CONCAT('Martina', '.', 'Ibanez', '@mail.com')), 1);

SET @nuevo_legajo = LAST_INSERT_ID();

INSERT INTO inscripcion (legajo, id_materia, id_periodo, fecha_insc)
SELECT @nuevo_legajo, pm.id_materia,
       (SELECT id_periodo FROM periodo_lectivo
        WHERE anio = 2026 AND cuatrimestre = 'SEGUNDO'),
       CURDATE()
FROM plan_materia AS pm
WHERE pm.id_carrera = 1 AND pm.anio_cursado = 1;

COMMIT;

-- 5.2 Corrección de notas con error: se aplica un "redondeo" a TODAS
-- las inscripciones por olvidar el WHERE. Se detecta y se deshace
-- con ROLLBACK; los datos vuelven a su estado anterior.
START TRANSACTION;

UPDATE inscripcion SET nota = CEIL(nota);              -- ¡sin WHERE!
SELECT legajo, id_materia, nota FROM inscripcion WHERE legajo = 1003;

ROLLBACK;

SELECT legajo, id_materia, nota FROM inscripcion WHERE legajo = 1003;

-- 5.3 Cierre de cursada: las inscripciones de 2026-1 que quedaron en
-- REGULAR con nota 8 o más pasan a PROMOCIONADO, y se dan de baja las
-- inscripciones LIBRE sin nota de ese período. DELETE con subconsulta.
START TRANSACTION;

UPDATE inscripcion
SET condicion = 'PROMOCIONADO'
WHERE condicion = 'REGULAR'
  AND nota >= 8
  AND id_periodo = (SELECT id_periodo FROM periodo_lectivo
                    WHERE anio = 2026 AND cuatrimestre = 'PRIMERO');

DELETE FROM inscripcion
WHERE condicion = 'LIBRE'
  AND nota IS NULL
  AND id_periodo IN (SELECT id_periodo FROM periodo_lectivo WHERE anio = 2026);

COMMIT;

-- ============================================================
-- PARTE 6 - CONSULTAS DE EJEMPLO
-- ============================================================

-- 6.1 JOIN + GROUP BY + HAVING: materias con 2 o más inscriptos,
-- cantidad de inscriptos y promedio de notas.
SELECT m.nombre                AS materia,
       COUNT(*)                AS inscriptos,
       ROUND(AVG(i.nota), 2)   AS promedio_nota,
       MAX(i.nota)             AS nota_maxima
FROM inscripcion AS i
INNER JOIN materia AS m ON m.id_materia = i.id_materia
GROUP BY m.id_materia, m.nombre
HAVING COUNT(*) >= 2
ORDER BY inscriptos DESC, materia;

-- 6.2 LIKE con comodines: materias de programación o bases de datos
-- y las carreras en cuyo plan figuran.
SELECT m.nombre AS materia, c.nombre AS carrera, pm.anio_cursado
FROM materia AS m
INNER JOIN plan_materia AS pm ON pm.id_materia = m.id_materia
INNER JOIN carrera      AS c  ON c.id_carrera  = pm.id_carrera
WHERE m.nombre LIKE 'Program%' OR m.nombre LIKE '%Datos%'
ORDER BY m.nombre, c.nombre;

-- 6.3 Subconsulta: alumnos cuyo promedio supera al promedio general.
SELECT a.legajo, a.apellido, a.nombre, ROUND(AVG(i.nota), 2) AS promedio
FROM alumno AS a
INNER JOIN inscripcion AS i ON i.legajo = a.legajo
WHERE i.nota IS NOT NULL
GROUP BY a.legajo, a.apellido, a.nombre
HAVING AVG(i.nota) > (SELECT AVG(nota) FROM inscripcion WHERE nota IS NOT NULL)
ORDER BY promedio DESC;

-- 6.4 Vistas.
SELECT * FROM vw_rendimiento_alumno ORDER BY legajo;
SELECT * FROM vw_oferta_academica WHERE periodo = '2026 - SEGUNDO' ORDER BY materia;

-- ============================================================
-- FIN DEL SCRIPT
-- ============================================================
