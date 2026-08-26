USE MetroLima_Linea1;
GO


--=================================================
-- PROCEDIMIENTO ALMACENADO sp_comparar_escenarios
--=================================================

/*
Procedimiento almacenado que devuelve para cada estación, 
un resumen agregado (promedio a través de todas las horas) 
comparando los 3 escenarios, más una columna de 
recomendación (escenario que reduce más la saturación).
*/

CREATE OR ALTER PROCEDURE sp_comparar_escenarios
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        e.codigo_estacion,
        e.nombre_estacion,
        f.escenario,
        AVG(f.pct_saturacion) AS pct_saturacion_promedio,
        MAX(f.pct_saturacion) AS pct_saturacion_maximo,
        AVG(f.espera_promedio_min) AS espera_promedio_min,
        SUM(f.pasajeros_sin_abordar) AS total_pasajeros_sin_abordar
    FROM fact_simulacion_escenarios f
    INNER JOIN dim_estacion e ON f.id_estacion = e.id_estacion
    GROUP BY e.codigo_estacion, e.nombre_estacion, f.escenario
    ORDER BY e.codigo_estacion, 
        CASE f.escenario 
            WHEN 'actual' THEN 1 
            WHEN 'mas_20pct' THEN 2 
            WHEN 'mas_50pct' THEN 3 
        END;
END;
GO

EXEC sp_comparar_escenarios;

--=================================================
-- PROCEDIMIENTO ALMACENADO sp_estaciones_prioritarias
--=================================================

/*
Procedimiento almacenado que identifica, en el escenario actual, 
cuáles estaciones tienen mayor saturación promedio.
*/

CREATE OR ALTER PROCEDURE sp_estaciones_prioritarias
    @top_n INT = 5
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (@top_n)
        e.codigo_estacion,
        e.nombre_estacion,
        AVG(f.pct_saturacion) AS pct_saturacion_promedio,
        MAX(f.pct_saturacion) AS pct_saturacion_maximo
    FROM fact_simulacion_escenarios f
    INNER JOIN dim_estacion e ON f.id_estacion = e.id_estacion
    WHERE f.escenario = 'actual'
    GROUP BY e.codigo_estacion, e.nombre_estacion
    ORDER BY pct_saturacion_promedio DESC;
END;
GO

EXEC sp_estaciones_prioritarias;        
EXEC sp_estaciones_prioritarias @top_n = 10;  