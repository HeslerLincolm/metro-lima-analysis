# Diccionario de Datos

Detalle de tablas, vistas y columnas de la base de datos `MetroLima_Linea1`.

---

## Tablas dimensión

### `dim_estacion`

| Columna | Tipo | Descripción |
|---|---|---|
| `id_estacion` | INT (PK) | Identificador interno autogenerado |
| `codigo_estacion` | VARCHAR(3) | Código original de la estación ("01" a "26") |
| `nombre_estacion` | VARCHAR(100) | Nombre de la estación |

26 registros. Corresponde exclusivamente a estaciones de Línea 1 (concesión Tren Urbano de Lima S.A.).

### `dim_tipo_pase`

| Columna | Tipo | Descripción |
|---|---|---|
| `id_tipo_pase` | INT (PK) | Identificador interno autogenerado |
| `codigo_pase` | VARCHAR(2) | Código del tipo de pase ("00" a "12") |
| `descripcion_pase` | VARCHAR(100) | Descripción (ej. "Normal", "PNP", "OSITRAN") |

13 registros.

---

## Tablas de hechos

### `fact_afluencia`

Registro histórico de afluencia de pasajeros por estación, fecha, hora y categoría.

| Columna | Tipo | Descripción |
|---|---|---|
| `id_afluencia` | BIGINT (PK) | Identificador interno autogenerado |
| `id_estacion` | INT (FK) | Referencia a `dim_estacion` |
| `id_tipo_pase` | INT (FK) | Referencia a `dim_tipo_pase` |
| `fecha` | DATE | Fecha del registro |
| `anio` | SMALLINT | Año |
| `periodo` | INT | Periodo en formato YYYYMM |
| `rango_horario` | VARCHAR(20) | Franja horaria en texto (ej. "5-6 h"), o "SIN REGISTRO" |
| `hora_inicio` | TINYINT (NULL) | Hora de inicio de la franja (NULL si "SIN REGISTRO") |
| `hora_fin` | TINYINT (NULL) | Hora de fin de la franja (NULL si "SIN REGISTRO") |
| `tipo_pasajero` | VARCHAR(50) | Categoría de pasajero (2 valores) |
| `tipo_tarifa` | VARCHAR(50) | Categoría de tarifa (3 valores) |
| `numero_pasajeros` | INT | Cantidad de pasajeros (≥ 0, validado con CHECK constraint) |

~790 273 filas.

**Nota sobre "SIN REGISTRO":** categoría explícita para pases libres/exonerados que no traen desagregación horaria en la fuente original. No es un error de carga, es una característica del sistema de origen.

### `fact_simulacion_escenarios`

Resultados de la simulación de colas (SimPy) para cada combinación estación-hora-escenario.

| Columna | Tipo | Descripción |
|---|---|---|
| `id_simulacion` | BIGINT (PK) | Identificador interno autogenerado |
| `id_estacion` | INT (FK) | Referencia a `dim_estacion` |
| `hora` | TINYINT | Hora del día simulada (5 a 22) |
| `escenario` | VARCHAR(20) | `actual`, `mas_20pct`, o `mas_50pct` |
| `intervalo_trenes_min` | DECIMAL(5,2) | Minutos entre trenes en ese escenario/hora |
| `lambda_pasajeros_hora` | DECIMAL(10,2) | Tasa de llegada promedio de pasajeros (histórica, real) |
| `pasajeros_atendidos` | INT | Pasajeros que lograron abordar en la simulación |
| `espera_promedio_min` | DECIMAL(5,2) | Tiempo de espera promedio simulado, en minutos |
| `espera_maxima_min` | DECIMAL(5,2) | Tiempo de espera máximo simulado, en minutos |
| `pasajeros_sin_abordar` | INT | Pasajeros que quedaron en cola al cierre de la hora simulada |
| `trenes_por_hora` | DECIMAL(5,2) | Cantidad de trenes en esa hora/escenario |
| `capacidad_hora` | DECIMAL(10,2) | Capacidad total de transporte en esa hora (trenes × capacidad por tren) |
| `pct_saturacion` | DECIMAL(6,3) | `lambda_pasajeros_hora / capacidad_hora × 100` — **ya expresado en porcentaje** (16.29 = 16.29%, no 0.1629) |

1,404 filas (468 combinaciones estación-hora × 3 escenarios).

**Nota metodológica:** `lambda_pasajeros_hora` es un promedio calculado sobre todo el periodo 2025 – jun. 2026, sin distinguir entre años. Cada hora se simula de forma independiente (sin arrastre de cola de la hora anterior).

---

## Vistas

### `vw_afluencia_diaria`

Afluencia agregada por estación, fecha y hora (sin desagregar por tipo de pasajero/tarifa/pase). Excluye filas "SIN REGISTRO".

| Columna | Descripción |
|---|---|
| `codigo_estacion`, `nombre_estacion` | Identificación de estación |
| `fecha`, `anio`, `hora_inicio` | Dimensión temporal |
| `total_pasajeros` | Suma de pasajeros para esa combinación |

255,528 filas.

### `vw_afluencia_por_categoria`

Afluencia agregada por estación, año, y categorías (tipo de pasajero, tarifa, pase). Usada para los visuales de composición del Acto 1.

| Columna | Descripción |
|---|---|
| `codigo_estacion` | Identificación de estación |
| `anio` | Año |
| `tipo_pasajero`, `tipo_tarifa`, `tipo_pase` | Categorías |
| `total_pasajeros` | Suma de pasajeros para esa combinación |

### `Dim_Anio` (tabla calculada en Power BI)

Tabla de dimensión de años (2025, 2026), creada para permitir el filtrado simultáneo de `vw_afluencia_diaria` y `vw_afluencia_por_categoria` sin relacionar ambas tablas de hechos directamente entre sí (lo cual generaba duplicación de filas por una relación varios-a-varios).

---

## Medidas DAX principales (Power BI)

| Medida | Fórmula (resumen) | Unidad |
|---|---|---|
| `Espera Promedio` | `AVERAGE(espera_promedio_min)` | Minutos |
| `Saturacion Promedio` | `AVERAGE(pct_saturacion)` | Porcentaje (ya multiplicado ×100 en origen) |
| `Saturacion Maxima Sistema` | `MAX(pct_saturacion)` | Porcentaje |
| `Saturacion Promedio Sistema` | Promedio fijo sobre las 26 estaciones, escenario actual (ignora filtros de estación) | Porcentaje |
| `% Reduccion Tiempo Espera` | `(Espera Actual - Espera Escenario) / Espera Actual` | Decimal (requiere formato % de Power BI) |
| `% del Total Pasajeros` | Proporción de una categoría sobre el total, respetando el filtro de año | Decimal (requiere formato % de Power BI) |

**Importante:** `pct_saturacion` (de SQL) y `% Reduccion Tiempo Espera` (calculada en DAX) tienen convenciones de formato distintas — la primera ya viene en escala 0-100, la segunda en escala 0-1. Aplicar el formato "Porcentaje" de Power BI a `pct_saturacion` duplicaría la escala incorrectamente.

---

## Estaciones prioritarias identificadas

| Estación | Saturación promedio | Saturación máxima | Hora pico |
|---|---|---|---|
| Gamarra | 7.97% | 16.29% | 16h |
| Bayóvar | 7.06% | 15.52% | 9h |
| La Cultura | 6.84% | 12.65% | 16h |
| Villa El Salvador | 5.54% | 11.11% | — |
| Miguel Grau | 5.35% | 9.25% | — |

Referencia: saturación promedio del sistema completo = **3.12%**.
