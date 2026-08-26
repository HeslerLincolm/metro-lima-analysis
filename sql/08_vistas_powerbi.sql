USE MetroLima_Linea1;
GO

--==========================================
-- CREACIÓN DE LA VISTA vw_afluencia_diaria
--==========================================

CREATE VIEW vw_afluencia_diaria AS
SELECT 
    e.codigo_estacion,
    e.nombre_estacion,
    f.fecha,
    f.anio,
    f.hora_inicio,
    SUM(f.numero_pasajeros) AS total_pasajeros
FROM fact_afluencia f
INNER JOIN dim_estacion e ON f.id_estacion = e.id_estacion
WHERE f.rango_horario <> 'SIN REGISTRO'
GROUP BY e.codigo_estacion, e.nombre_estacion, f.fecha, f.anio, f.hora_inicio;
GO

--=================================================
-- CREACIÓN DE LA VISTA vw_afluencia_por_categoria
--=================================================

CREATE VIEW vw_afluencia_por_categoria AS
SELECT 
    e.codigo_estacion,
    f.anio,
    f.tipo_pasajero,
    f.tipo_tarifa,
    tp.descripcion_pase AS tipo_pase,
    SUM(f.numero_pasajeros) AS total_pasajeros
FROM fact_afluencia f
INNER JOIN dim_estacion e ON f.id_estacion = e.id_estacion
INNER JOIN dim_tipo_pase tp ON f.id_tipo_pase = tp.id_tipo_pase
GROUP BY e.codigo_estacion, f.anio, f.tipo_pasajero, f.tipo_tarifa, tp.descripcion_pase;
GO
