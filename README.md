# Análisis de la capacidad y la afluencia del Metro de Lima, Línea 1

Simulación de colas y análisis de saturación basado en datos reales de afluencia de pasajeros, obtenidos del Portal de Datos Abiertos de OSITRAN. El proyecto combina Excel, SQL Server, Python y Power BI en un pipeline completo.

**Periodo analizado:** Enero 2025 – Junio 2026
**Alcance:** Línea 1 del Metro de Lima (26 estaciones)

---

## Objetivo del proyecto

Responder, a partir de evidencia cuantitativa, las siguientes preguntas clave para la toma de decisiones operativas en la red:

1. **Magnitud y evolución del sistema** — ¿Cuál es el volumen, la composición y la tendencia temporal de la afluencia de pasajeros?
2. **Identificación de puntos críticos** — ¿Qué estaciones y franjas horarias concentran la mayor presión operativa respecto a su capacidad instalada?
3. **Simulación de intervenciones** — ¿Cuál es el impacto proyectado en la saturación y tiempos de espera al optimizar la frecuencia de trenes en puntos críticos?

El dashboard en Power BI replica esta lógica mediante una narrativa analítica en tres bloques, facilitando la navegación desde el diagnóstico general hasta la priorización de acciones.

---

## Vista previa del dashboard

El dashboard está organizado en 4 páginas con navegación tipo pestañas, siguiendo una narrativa en tres partes.

### Presentación
![Página de presentación](docs/images/01_presentacion.png)

### Dimensión y Alcance de la Red
![Parte 1: Cobertura](docs/images/02_cobertura.png)

### Puntos Críticos de Saturación
![Parte 2: Saturación](docs/images/03_saturacion.png)

### Simulación de Escenarios
![Parte 3: Simulación](docs/images/04_simulacion.png)

---

## Arquitectura del proyecto

```
Datos Abiertos OSITRAN → Excel (limpieza y profiling)
                              ↓
                    SQL Server (staging → transformación → modelo estrella)
                              ↓
                    Python (cálculo de demanda real + simulación de colas con SimPy)
                              ↓
                    SQL Server (carga de resultados de simulación)
                              ↓
                    Power BI (dashboard ejecutivo en 3 partes)
```

| Etapa | Herramienta | Rol |
|---|---|---|
| Extracción | Portal OSITRAN | Fuente de datos real (afluencia por estación, hora, tipo de pasajero/tarifa/pase) |
| Limpieza y profiling | Excel | Detección de inconsistencias, separación de campos, tratamiento de valores especiales |
| Modelado y carga | SQL Server | Esquema estrella, staging, transformación, optimización con índices, stored procedures |
| Análisis avanzado | Python (pandas, SimPy) | Cálculo de tasa de llegada real (λ) y simulación de colas M/D/c con 3 escenarios |
| Visualización | Power BI | Dashboard ejecutivo interactivo con navegación narrativa en 3 partes |

---

## Fuente de datos

**Portal:** [Datos Abiertos OSITRAN](https://serviciosdigitales.ositran.gob.pe:8443/PortalDatosOsitran/reporte.jsp?code=23)
**Dataset original:** 790 273 filas (2025 – junio 2026), 11 columnas
**Columnas originales:** Entidad prestadora, Concesión, Año, Periodo, Estación, Fecha, Rango Horario, Tipo Pasajero, Tipo Tarifa, Tipo Pase, Número de Pasajeros

### Decisión de alcance: exclusión de Línea 2

El dataset original contenía datos mezclados de **dos concesiones distintas**: Tren Urbano de Lima S.A. (Línea 1, 26 estaciones) y Metro de Lima Línea 2 S.A. (5 estaciones: E20-E24). Se decidió **excluir Línea 2** del análisis por tratarse de un sistema con historial operativo de características de capacidad y frecuencia no comparables a la Línea 1.

---

## Limpieza y calidad de datos (Excel)

Principales hallazgos y decisiones durante el profiling:

- **Formato mixto de estaciones**: 26 estaciones con formato `"N.- NOMBRE"` y 5 estaciones (Línea 2, excluidas) con formato `"EXX NOMBRE"`. Se separaron en `codigo_estacion` y `nombre_estacion`.
- **Categoría "SIN REGISTRO"**: Un gran porcentaje de filas correspondientes a pases libres y exonerados no traen desagregación por rango horario. Se etiquetó explícitamente como `"SIN REGISTRO"` en lugar de dejar el valor nulo sin documentar, preservando la información para análisis que no dependen de la hora.
- **Separación de hora**: `Rango Horario` (ej. "5-6 h") se descompuso en `hora_inicio` y `hora_fin` (numéricos, NULL para "SIN REGISTRO") para permitir ordenamiento cronológico correcto y cálculos.
- **Código de Tipo de Pase**: separado en `codigo_pase` (00-12) y `descripcion_pase`, tras confirmar 13 categorías consistentes una vez excluida Línea 2.

> El dato crudo original (`data/raw/afluencia_ositran_original.xlsx`) se conserva como respaldo de trazabilidad. El proceso de limpieza se aplicó directamente sobre el archivo de trabajo hasta obtener `data/processed/afluencia_linea1_limpia.csv`, el cual alimenta el resto del pipeline.

---

## 🗄️ Modelo de datos (SQL Server)

Base de datos: `MetroLima_Linea1`

### Esquema estrella

```
dim_estacion (id_estacion PK, codigo_estacion, nombre_estacion)
dim_tipo_pase (id_tipo_pase PK, codigo_pase, descripcion_pase)

fact_afluencia (
  id_afluencia PK, id_estacion FK, id_tipo_pase FK,
  fecha, anio, periodo, rango_horario, hora_inicio, hora_fin,
  tipo_pasajero, tipo_tarifa, numero_pasajeros
)

fact_simulacion_escenarios (
  id_simulacion PK, id_estacion FK, hora, escenario,
  intervalo_trenes_min, lambda_pasajeros_hora, pasajeros_atendidos,
  espera_promedio_min, espera_maxima_min, pasajeros_sin_abordar,
  trenes_por_hora, capacidad_hora, pct_saturacion
)
```

**Decisión de normalización:** `tipo_pasajero` (2 valores) y `tipo_tarifa` (3 valores) se mantuvieron como texto plano dentro de `fact_afluencia` en lugar de normalizarse en tablas dimensión — con tan pocas categorías, la normalización añadía complejidad sin beneficio real.

### Vistas para Power BI

- `vw_afluencia_diaria`: afluencia agregada por estación + fecha + hora (255,528 filas), excluyendo "SIN REGISTRO".
- `vw_afluencia_por_categoria`: afluencia agregada por estación + año + tipo de pasajero/tarifa/pase.

### Optimización de rendimiento

Se identificó una consulta de agregación con tiempo de ejecución superior a 4 minutos por ausencia de índice. Se creó un índice compuesto sobre las columnas de filtro/agrupación más usadas:

```sql
CREATE INDEX IX_fact_afluencia_estacion_hora 
ON fact_afluencia (id_estacion, hora_inicio, fecha)
INCLUDE (numero_pasajeros, rango_horario);
```

**Resultado:** tiempo de ejecución reducido de >4 minutos a ~7 segundos.

### Stored procedures

- `sp_comparar_escenarios`: compara saturación y espera promedio por estación entre los 3 escenarios simulados.
- `sp_estaciones_prioritarias`: retorna el Top N de estaciones con mayor saturación promedio en el escenario actual.

---

## Simulación de colas (Python)

### Enfoque

Modelo de colas simplificado (tipo M/D/c: llegadas de pasajeros aleatorias, servicio de trenes con intervalo fijo), implementado con **SimPy**, alimentado con la tasa de llegada real (λ) calculada a partir de los datos históricos por estación y hora.

### Parámetros del modelo

| Parámetro | Valor | Fuente |
|---|---|---|
| Capacidad por tren | 2,750 pasajeros | Estimado a partir de la capacidad total reportada del sistema (55,000 pax/hora) dividida entre la frecuencia de hora punta (20 trenes/hora) |
| Intervalo hora punta | 3 minutos | Fuentes públicas 2025-2026 |
| Intervalo hora valle | 6 minutos | Estimación conservadora |
| Horas punta | 6, 7, 8, 17, 18, 19, 20, 21 | Ajustado tras validar contra resultados iniciales |
| Horario operativo | 5h - 22h | Confirmado con fuentes públicas |

### Escenarios simulados

- **actual**: frecuencia real del sistema.
- **mas_20pct**: +20% de trenes.
- **mas_50pct**: +50% de trenes.

Se simularon las 468 combinaciones estación-hora para cada escenario (1,404 filas totales).

### Métrica principal: % de saturación

```
% Saturación = (λ pasajeros/hora) / (capacidad_hora)
```

Se prefirió esta métrica sobre `espera_promedio_min` como criterio de priorización, ya que esta última resultó estadísticamente inestable en horas de muy baja demanda (madrugada), donde pocos pasajeros con esperas puntuales distorsionaban el promedio.

### Hallazgo principal

Las estaciones **Gamarra**, **Bayóvar**, **La Cultura**, **Villa El Salvador** y **Miguel Grau** concentran sistemáticamente la mayor presión de demanda relativa (saturación promedio de 5.5% a 8.0%, frente a un promedio del sistema de 3.12%). Gamarra alcanza su pico en 16.29% de saturación a las 16h.

**Interpretación:** el problema no es ausencia de trenes, sino una frecuencia uniforme que no refleja la distribución real y desigual de la demanda entre estaciones.

---

## Supuestos y limitaciones

- **Agregación de años**: los cálculos de λ y saturación promedian 2025 y 2026 (parcial) de forma conjunta, sin distinguir entre años. Un análisis futuro podría desagregar por año para detectar tendencias de crecimiento.
- **Simulación por hora independiente**: cada hora se simula de forma aislada, sin arrastrar la cola pendiente de la hora anterior. En estaciones de alta demanda sostenida (ej. Gamarra), esto podría subestimar la saturación real acumulada a lo largo del día.
- **Capacidad de tren estimada**: no se tuvo acceso a la capacidad exacta por tren; se estimó a partir de cifras agregadas del sistema reportadas públicamente.
- **No se modela capacidad física de andén**: el modelo mide capacidad de transporte (trenes), no espacio físico de espera — la saturación percibida por los usuarios podría derivar también de este factor no capturado.
- **Sin validación contra mediciones reales de campo**: el modelo no fue calibrado ni contrastado con tiempos de espera medidos en campo; sus parámetros se basan en fuentes públicas oficiales.
- **Categoría "SIN REGISTRO"**: pases libres/exonerados  no participan en el análisis de colas por hora, pero sí en los análisis agregados de volumen y composición.

---

## Estructura del repositorio

```
metro-lima-analysis/
├── data/
│   ├── raw/
│   │   └── afluencia_ositran_original.xlsx   
│   └── processed/
│       ├── afluencia_linea1_limpia.csv       
│       ├── lambda_estacion_hora.csv          
│       └── resultados_simulacion_escenarios.csv  
├── sql/
│   ├── 01_create_database.sql
│   ├── 02_create_schema.sql          
│   ├── 03_load_dimensiones.sql
│   ├── 04_staging_y_carga.sql
│   ├── 05_consultas.sql
│   ├── 06_carga_simulacion_escenarios.sql
│   ├── 07_stored_procedures.sql
│   └── 08_vistas_powerbi.sql
├── python/
│   ├── conexion_sql.py
│   ├── calcular_lambda.py
│   ├── simulacion_colas.py
│   └── requirements.txt
├── powerbi/
│   └── dashboard_metro_lima.pbix
├── docs/
│   └── diccionario_datos.md
└── README.md
```

---

## Replicar el proyecto

1. Clonar el repositorio.
2. Instalar las dependencias de Python: `pip install -r requirements.txt`
3. Ejecutar los scripts SQL en orden (`sql/01_...` a `sql/08_...`) sobre una instancia de SQL Server.
4. Ajustar la ruta del CSV en `sql/04_staging_y_carga.sql` según el entorno.
5. Ejecutar `python/calcular_lambda.py` y luego `python/simulacion_colas.py`.
6. Cargar los resultados a SQL Server con `sql/06_carga_simulacion_escenarios.sql`.
7. Abrir `powerbi/dashboard_metro_lima.pbix` y actualizar la conexión a la instancia local.

**Nota sobre el dataset completo:** el archivo `data/processed/afluencia_linea1_limpia.csv` se gestiona con [Git LFS](https://git-lfs.com/) por su tamaño.

---

## Stack tecnológico

Excel · SQL Server 2022 · Python (pandas, SimPy, pyodbc, SQLAlchemy) · Power BI Desktop

