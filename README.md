# Sistema Académico del Instituto — Base de Datos I, Parcial 2

Base de datos para administrar alumnos, docentes, carreras, materias, períodos lectivos, dictados e inscripciones de un instituto de educación superior.

**Instituto Superior Manuel Belgrano** · Tecnicatura Superior en Desarrollo de Software · 1.º año, sede Godoy Cruz · Ciclo lectivo 2026
**Docente:** Juan Caballero Gallar
**Integrantes:** Leandro Licata, Federico Cabrera, Gonzalo Tapia, Gustavo Di Paola

## Contenido

| Archivo | Descripción |
|---|---|
| [`sistema_academico.sql`](sistema_academico.sql) | DDL (8 tablas, 9 claves foráneas), datos de prueba, 2 vistas, DCL (5 roles y 6 usuarios), transacciones con `COMMIT`/`ROLLBACK` y consultas con `JOIN`, `GROUP BY`, `LIKE` y subconsultas. |
| [`consultas_peewee.py`](consultas_peewee.py) | `INSERT`, `SELECT`, `UPDATE` y `DELETE` con el ORM peewee sobre las tablas relacionadas `alumno` e `inscripcion`. |
| [`Parcial2_BDI_Sistema_Academico.pdf`](Parcial2_BDI_Sistema_Academico.pdf) | Documentación: stack, modelos conceptual, lógico y físico, diccionario de datos y retrospectiva. |
| [`diagramas/`](diagramas) | Diagramas en PNG y SVG en tamaño completo. |

## Cómo ejecutarlo

Requisitos: MySQL 8.0 y Python 3.10 o superior.

1. En MySQL Workbench, abrir `sistema_academico.sql` y ejecutarlo completo (rayo, `Ctrl+Shift+Enter`) con un usuario administrador. Crea la base `sistema_academico` desde cero, la puebla y crea los usuarios, entre ellos `app_python`.
2. Instalar las dependencias y correr el programa:

   ```bash
   pip install peewee pymysql tabulate python-dotenv
   python consultas_peewee.py
   ```

   Por defecto se conecta a `localhost:3306` con el usuario `app_python`. Para cambiarlo, editar el archivo `.env` (variables `DB_HOST`, `DB_PORT`, `DB_USER` y `DB_PASSWORD`; hay un modelo en `.env.example`). El `.env` no se sube al repositorio. El programa da de alta un alumno de prueba y al final lo borra, así que se puede ejecutar varias veces.

## Modelo lógico

![Modelo lógico en notación pata de gallo](diagramas/modelo_logico_pata_de_gallo.png)

> Las contraseñas del script son de uso académico; no reutilizarlas en una instalación real.
