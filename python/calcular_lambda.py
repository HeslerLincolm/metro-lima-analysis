import pandas as pd
from conexion_sql import conectar_sqlalchemy

def obtener_lambda_por_estacion_hora():
    """
    Calcula la tasa de llegada promedio (lambda) de pasajeros 
    por estación y hora, usando datos reales de fact_afluencia.
    Excluye filas 'SIN REGISTRO' (sin hora definida).
    """
    engine = conectar_sqlalchemy()

    query = """
    SELECT 
        e.codigo_estacion,
        e.nombre_estacion,
        f.hora_inicio,
        f.fecha,
        SUM(f.numero_pasajeros) AS total_pasajeros_dia
    FROM fact_afluencia f
    INNER JOIN dim_estacion e ON f.id_estacion = e.id_estacion
    WHERE f.rango_horario <> 'SIN REGISTRO'
    GROUP BY e.codigo_estacion, e.nombre_estacion, f.hora_inicio, f.fecha
    """

    df = pd.read_sql(query, engine)
    return df

if __name__ == "__main__":
    df = obtener_lambda_por_estacion_hora()
    print(f"Filas obtenidas: {len(df)}")
    print(df.head(10))

    # Promedio real (lambda) por estación-hora, across todos los días
    df_lambda = (
        df.groupby(["codigo_estacion", "nombre_estacion", "hora_inicio"])
        ["total_pasajeros_dia"]
        .mean()
        .reset_index()
        .rename(columns={"total_pasajeros_dia": "lambda_pasajeros_hora"})
    )

    print("\n--- Lambda (promedio) por estación-hora ---")
    print(df_lambda.head(15))

    # Verificación de completitud 
    print(f"\nFilas en df_lambda: {len(df_lambda)}")
    print(f"Estaciones únicas: {df_lambda['codigo_estacion'].nunique()}")
    print(f"Horas únicas: {df_lambda['hora_inicio'].nunique()}")

    # El código mantenga el formato con cero
    df_lambda["codigo_estacion"] = df_lambda["codigo_estacion"].astype(str).str.zfill(2)

    # Guardar para uso posterior en la simulación
    df_lambda.to_csv("../data/processed/lambda_estacion_hora.csv", index=False)
    print("\n Archivo guardado: lambda_estacion_hora.csv")