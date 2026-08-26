import pyodbc
import pandas as pd
from sqlalchemy import create_engine
import urllib

# CONFIGURACIÓN DE CONEXIÓN

SERVIDOR = r"DESKTOP-TOL7S9U\SQLEXPRESS"
BASE_DATOS = "MetroLima_Linea1"

# Cadena de conexión con Windows Authentication + Driver 18
cadena_conexion = (
    f"DRIVER={{ODBC Driver 18 for SQL Server}};"
    f"SERVER={SERVIDOR};"
    f"DATABASE={BASE_DATOS};"
    f"Trusted_Connection=yes;"
    f"TrustServerCertificate=yes;"
)

def conectar_pyodbc():
    """Conexión directa con pyodbc (para pruebas rápidas)."""
    conn = pyodbc.connect(cadena_conexion)
    return conn

def conectar_sqlalchemy():
    """Conexión con SQLAlchemy (recomendado para usar con pandas)."""
    params = urllib.parse.quote_plus(cadena_conexion)
    engine = create_engine(f"mssql+pyodbc:///?odbc_connect={params}")
    return engine


# PRUEBA DE CONEXIÓN

if __name__ == "__main__":
    try:
        conn = conectar_pyodbc()
        cursor = conn.cursor()
        cursor.execute("SELECT COUNT(*) FROM fact_afluencia;")
        resultado = cursor.fetchone()
        print(f"Conexión exitosa. Total de filas en fact_afluencia: {resultado[0]}")
        conn.close()
    except Exception as e:
        print(f"Error de conexión: {e}")