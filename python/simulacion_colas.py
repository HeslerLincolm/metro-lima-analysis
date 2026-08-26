import simpy
import numpy as np
import pandas as pd

# PARÁMETROS DEL SISTEMA (basados en datos reales conocidos)

CAPACIDAD_TREN = 2750       
INTERVALO_HORA_PUNTA = 3     # minutos entre trenes en hora punta
INTERVALO_HORA_VALLE = 6     # minutos entre trenes en hora valle
HORAS_PUNTA = [6, 7, 8, 17, 18, 19, 20, 21]  # ajustar según el sistema real

DURACION_SIMULACION_MIN = 60  # simulamos 1 hora completa

def obtener_intervalo(hora, factor_frecuencia=1.0):
    """
    Devuelve el intervalo entre trenes según si es hora punta o valle,
    ajustado por un factor de frecuencia (1.0 = actual, <1.0 = más trenes).
    """
    intervalo_base = INTERVALO_HORA_PUNTA if hora in HORAS_PUNTA else INTERVALO_HORA_VALLE
    return intervalo_base * factor_frecuencia


# SIMULACIÓN

class EstacionMetro:
    def __init__(self, env, capacidad_tren, intervalo_trenes):
        self.env = env
        self.capacidad_tren = capacidad_tren
        self.intervalo_trenes = intervalo_trenes
        self.cola = []                  # lista de tiempos de llegada de pasajeros esperando
        self.tiempos_espera = []        # registro de cuánto esperó cada pasajero

    def llegada_pasajero(self, tiempo_llegada):
        self.cola.append(tiempo_llegada)

    def llegada_tren(self):
        """Cada vez que llega un tren, se suben hasta CAPACIDAD_TREN pasajeros."""
        abordan = self.cola[:self.capacidad_tren]
        self.cola = self.cola[self.capacidad_tren:]  # quedan los que no alcanzaron

        tiempo_actual = self.env.now
        for tiempo_llegada in abordan:
            espera = tiempo_actual - tiempo_llegada
            self.tiempos_espera.append(espera)


def generador_pasajeros(env, estacion, lambda_por_hora):
    """Genera llegadas de pasajeros siguiendo un proceso de Poisson."""
    lambda_por_minuto = lambda_por_hora / 60
    while True:
        # tiempo entre llegadas (distribución exponencial)
        tiempo_entre_llegadas = np.random.exponential(1 / lambda_por_minuto)
        yield env.timeout(tiempo_entre_llegadas)
        estacion.llegada_pasajero(env.now)


def generador_trenes(env, estacion):
    """Genera llegadas de trenes cada X minutos (intervalo fijo)."""
    while True:
        yield env.timeout(estacion.intervalo_trenes)
        estacion.llegada_tren()

def simular_estacion_hora(lambda_por_hora, hora, factor_frecuencia=1.0, duracion_min=DURACION_SIMULACION_MIN):
    """Corre la simulación para una estación en una hora específica, con un factor de frecuencia dado."""
    intervalo = obtener_intervalo(hora, factor_frecuencia)

    env = simpy.Environment()
    estacion = EstacionMetro(env, CAPACIDAD_TREN, intervalo)

    env.process(generador_pasajeros(env, estacion, lambda_por_hora))
    env.process(generador_trenes(env, estacion))

    env.run(until=duracion_min)

    if estacion.tiempos_espera:
        espera_promedio = np.mean(estacion.tiempos_espera)
        espera_maxima = np.max(estacion.tiempos_espera)
    else:
        espera_promedio = 0
        espera_maxima = 0

    pasajeros_sin_abordar = len(estacion.cola)

    return {
        "hora": hora,
        "intervalo_trenes_min": round(intervalo, 2),
        "lambda_pasajeros_hora": lambda_por_hora,
        "pasajeros_atendidos": len(estacion.tiempos_espera),
        "espera_promedio_min": round(espera_promedio, 2),
        "espera_maxima_min": round(espera_maxima, 2),
        "pasajeros_sin_abordar_al_cierre": pasajeros_sin_abordar,
    }


# SIMULACIÓN COMPLETA: 26 estaciones × 18 horas

ESCENARIOS = {
    "actual": 1.0,
    "mas_20pct": 1 / 1.2,   # 20% más trenes -> intervalo se reduce
    "mas_50pct": 1 / 1.5,   # 50% más trenes -> intervalo se reduce
}

if __name__ == "__main__":
    df_lambda = pd.read_csv(
        "data/processed/lambda_estacion_hora.csv",
        dtype={"codigo_estacion": str}
    )

    resultados = []

    for _, fila in df_lambda.iterrows():
        for nombre_escenario, factor in ESCENARIOS.items():
            resultado = simular_estacion_hora(
                lambda_por_hora=fila["lambda_pasajeros_hora"],
                hora=fila["hora_inicio"],
                factor_frecuencia=factor
            )
            resultado["codigo_estacion"] = fila["codigo_estacion"]
            resultado["nombre_estacion"] = fila["nombre_estacion"]
            resultado["escenario"] = nombre_escenario
            resultados.append(resultado)

    df_resultados = pd.DataFrame(resultados)

    # % de saturación por fila
    df_resultados["trenes_por_hora"] = 60 / df_resultados["intervalo_trenes_min"]
    df_resultados["capacidad_hora"] = df_resultados["trenes_por_hora"] * CAPACIDAD_TREN
    df_resultados["pct_saturacion"] = (df_resultados["lambda_pasajeros_hora"] / df_resultados["capacidad_hora"]) * 100

    # Vista rápida: comparación de Gamarra a las 16h entre los 3 escenarios
    print("\n--- Comparación de escenarios: GAMARRA, hora 16h ---")
    comparacion = df_resultados[
        (df_resultados["nombre_estacion"] == "GAMARRA") & 
        (df_resultados["hora"] == 16)
    ][["escenario", "intervalo_trenes_min", "pct_saturacion", "espera_promedio_min", "pasajeros_sin_abordar_al_cierre"]]
    print(comparacion)

    df_resultados.to_csv("data/processed/resultados_simulacion_escenarios.csv", index=False)
    print(f"\n Archivo guardado: resultados_simulacion_escenarios.csv ({len(df_resultados)} filas)")
    