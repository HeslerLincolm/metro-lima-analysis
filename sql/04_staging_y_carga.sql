-- ============================================
-- CREACIÓN DE LA TABLA DE STAGING
-- ============================================

-- tabla temporal (staging)
-- fecha: texto temporal, en vez de DATE

CREATE TABLE staging_afluencia (
    entidad_prestadora VARCHAR(100),
    concesion          VARCHAR(10),
    anio               SMALLINT,
    periodo            INT,
    codigo_estacion    VARCHAR(3),
    nombre_estacion    VARCHAR(100),
    fecha              VARCHAR(20),      
    rango_horario      VARCHAR(20),
    hora_inicio        TINYINT NULL,
    hora_fin           TINYINT NULL,
    tipo_pasajero      VARCHAR(50),
    tipo_tarifa        VARCHAR(50),
    codigo_pase        VARCHAR(2),
    tipo_pase          VARCHAR(100),
    numero_pasajeros   INT
);
GO

-- ============================================
-- CARGAR DATA CON BULK INSERT
-- ============================================

BULK INSERT staging_afluencia
FROM 'C:\ruta\a\tu\proyecto\data\processed\afluencia_linea1_limpia.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ';',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);
GO

-- ==========================================================
-- TRANSFORMAR Y CARGAR LA DATA HACIA LA TABLA fact_afluencia
-- ==========================================================

INSERT INTO fact_afluencia (
    id_estacion, id_tipo_pase, fecha, anio, periodo,
    rango_horario, hora_inicio, hora_fin,
    tipo_pasajero, tipo_tarifa, numero_pasajeros
)
SELECT 
    e.id_estacion,
    tp.id_tipo_pase,
    CONVERT(DATE, s.fecha, 103) AS fecha,
    s.anio,
    s.periodo,
    s.rango_horario,
    s.hora_inicio,
    s.hora_fin,
    s.tipo_pasajero,
    s.tipo_tarifa,
    s.numero_pasajeros
FROM staging_afluencia s
INNER JOIN dim_estacion e 
    ON s.codigo_estacion = e.codigo_estacion
INNER JOIN dim_tipo_pase tp 
    ON s.codigo_pase = tp.codigo_pase;
GO

-- ==========================================================
-- ELIMINAR LA TABLA DE STAGING 
-- ==========================================================

DROP TABLE staging_afluencia;