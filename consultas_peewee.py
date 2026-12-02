"""
Base de Datos I - Examen Parcial N° 2
Sistema Académico del Instituto

Las 4 consultas básicas (INSERT, SELECT, UPDATE, DELETE) con el ORM
peewee sobre 2 tablas interrelacionadas: ALUMNO (1) --- (N) INSCRIPCION.

Requisitos:  pip install peewee pymysql tabulate python-dotenv
Antes de ejecutar, correr sistema_academico.sql en MySQL (crea y puebla
la base y el usuario app_python). La conexión se configura en el archivo
.env (DB_HOST, DB_PORT, DB_USER y DB_PASSWORD); si falta alguna variable
se usan los valores por defecto (localhost:3306, usuario app_python).
"""

import os
from datetime import date
from decimal import Decimal

from dotenv import load_dotenv
from peewee import (MySQLDatabase, Model, AutoField, CharField, DateField,
                    DecimalField, ForeignKeyField, IntegerField, IntegrityError,
                    JOIN, fn)
from tabulate import tabulate

load_dotenv()  # carga las variables del archivo .env en os.environ

db = MySQLDatabase(
    "sistema_academico",
    host=os.getenv("DB_HOST", "localhost"),
    port=int(os.getenv("DB_PORT", "3306")),
    user=os.getenv("DB_USER", "app_python"),
    password=os.getenv("DB_PASSWORD", "BDI_App_2026!"),
    charset="utf8mb4",
)


class BaseModel(Model):
    class Meta:
        database = db


class Alumno(BaseModel):
    legajo = AutoField()
    dni = CharField(max_length=10, unique=True)
    apellido = CharField(max_length=80)
    nombre = CharField(max_length=80)
    fecha_nac = DateField()
    direccion = CharField(max_length=150, null=True)
    telefono = CharField(max_length=30, null=True)
    email = CharField(max_length=120, unique=True)
    id_carrera = IntegerField()

    class Meta:
        table_name = "alumno"


class Inscripcion(BaseModel):
    id_inscripcion = AutoField()
    alumno = ForeignKeyField(Alumno, column_name="legajo", backref="inscripciones")
    id_materia = IntegerField()
    id_periodo = IntegerField()
    fecha_insc = DateField(default=date.today)
    condicion = CharField(max_length=15, default="CURSANDO")
    nota = DecimalField(max_digits=4, decimal_places=2, null=True)

    class Meta:
        table_name = "inscripcion"


DNI_NUEVO = "47999888"
PERIODO_ACTUAL = 4          # 2026 - SEGUNDO
MATERIAS_1ER_ANIO = [1, 2, 3, 4, 5, 6]


def seleccionar(filtro_apellido=None):
    """SELECT con JOIN entre las 2 tablas, GROUP BY, COUNT/AVG y LIKE."""
    consulta = (Alumno
                .select(Alumno.legajo, Alumno.apellido, Alumno.nombre,
                        fn.COUNT(Inscripcion.id_inscripcion).alias("inscripciones"),
                        fn.ROUND(fn.AVG(Inscripcion.nota), 2).alias("promedio"))
                .join(Inscripcion, JOIN.LEFT_OUTER)
                .group_by(Alumno.legajo, Alumno.apellido, Alumno.nombre)
                .order_by(Alumno.legajo))
    if filtro_apellido:
        consulta = consulta.where(Alumno.apellido ** filtro_apellido)  # LIKE
    print(tabulate(
        [[a.legajo, f"{a.apellido}, {a.nombre}", a.inscripciones, a.promedio or "-"]
         for a in consulta],
        ["Legajo", "Alumno", "Inscripciones", "Promedio"],
    ))


def detalle(dni):
    """SELECT de un alumno con sus inscripciones (JOIN INNER)."""
    filas = (Inscripcion
             .select(Inscripcion, Alumno)
             .join(Alumno)
             .where(Alumno.dni == dni)
             .order_by(Inscripcion.id_materia))
    print(tabulate(
        [[i.alumno.legajo, i.alumno.apellido, i.alumno.telefono or "-",
          i.id_materia, i.condicion, i.nota or "-"] for i in filas],
        ["Legajo", "Apellido", "Teléfono", "Materia", "Condición", "Nota"],
    ))


def insertar():
    """INSERT en ALUMNO y en INSCRIPCION dentro de una transacción."""
    with db.atomic() as transaccion:
        try:
            alumno = Alumno.create(dni=DNI_NUEVO, apellido="Paredes", nombre="Bruno",
                                   fecha_nac=date(2007, 8, 21),
                                   email="bruno.paredes@mail.com", id_carrera=1)
            Inscripcion.insert_many(
                [{"alumno": alumno, "id_materia": m, "id_periodo": PERIODO_ACTUAL}
                 for m in MATERIAS_1ER_ANIO]
            ).execute()
            transaccion.commit()
            print(f"Alumno {alumno.legajo} inscripto en {len(MATERIAS_1ER_ANIO)} materias.")
        except IntegrityError as error:
            transaccion.rollback()
            print(f"ROLLBACK: no se insertó nada ({error.args[1]}).")


def actualizar():
    """UPDATE en las 2 tablas: teléfono del alumno y condición de sus inscripciones."""
    with db.atomic():
        alumno = Alumno.get(Alumno.dni == DNI_NUEVO)
        alumno.telefono = "261-5009999"
        alumno.save()
        filas = (Inscripcion
                 .update(condicion="REGULAR", nota=Decimal("7.00"))
                 .where((Inscripcion.alumno == alumno) &
                        (Inscripcion.id_materia.in_([1, 2])))
                 .execute())
    print(f"Teléfono actualizado y {filas} inscripciones pasadas a REGULAR.")


def borrar():
    """DELETE en las 2 tablas: primero las inscripciones (hijas), luego el alumno."""
    with db.atomic():
        alumno = Alumno.get_or_none(Alumno.dni == DNI_NUEVO)
        if alumno is None:
            print("No hay alumno para borrar.")
            return
        filas = Inscripcion.delete().where(Inscripcion.alumno == alumno).execute()
        alumno.delete_instance()
    print(f"Borradas {filas} inscripciones y el alumno {alumno.legajo}.")


if __name__ == "__main__":
    db.connect()
    try:
        print("\n=== SELECT inicial (alumnos con cantidad de inscripciones y promedio) ===")
        seleccionar()

        print("\n=== INSERT (alumno + inscripciones en una transacción) ===")
        insertar()
        detalle(DNI_NUEVO)

        print("\n=== INSERT repetido (DNI duplicado -> ROLLBACK) ===")
        insertar()

        print("\n=== UPDATE (alumno + inscripciones) ===")
        actualizar()
        detalle(DNI_NUEVO)

        print("\n=== SELECT con LIKE: apellidos que empiezan con P ===")
        seleccionar("P%")

        print("\n=== DELETE (inscripciones + alumno) ===")
        borrar()
        seleccionar("P%")
    finally:
        db.close()
