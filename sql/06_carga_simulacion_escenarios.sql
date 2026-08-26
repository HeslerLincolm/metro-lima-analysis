USE MetroLima_Linea1;
GO

--=================================================
-- CREACIÓN DE LA TABLA fact_simulacion_escenarios
--=================================================

CREATE TABLE fact_simulacion_escenarios (
    id_simulacion              BIGINT IDENTITY(1,1) PRIMARY KEY,
    id_estacion                INT NOT NULL,
    hora                       TINYINT NOT NULL,
    escenario                  VARCHAR(20) NOT NULL,
    intervalo_trenes_min       DECIMAL(5,2) NOT NULL,
    lambda_pasajeros_hora      DECIMAL(10,2) NOT NULL,
    pasajeros_atendidos        INT NOT NULL,
    espera_promedio_min        DECIMAL(5,2) NOT NULL,
    espera_maxima_min          DECIMAL(5,2) NOT NULL,
    pasajeros_sin_abordar      INT NOT NULL,
    trenes_por_hora            DECIMAL(5,2) NOT NULL,
    capacidad_hora             DECIMAL(10,2) NOT NULL,
    pct_saturacion             DECIMAL(6,3) NOT NULL,

    CONSTRAINT FK_simulacion_estacion 
        FOREIGN KEY (id_estacion) REFERENCES dim_estacion(id_estacion)
);
GO

--=================================================
-- CREACIÓN DE LA TABLA staging_simulacion
--=================================================

CREATE TABLE staging_simulacion (
    hora                         TINYINT,
    intervalo_trenes_min         DECIMAL(5,2),
    lambda_pasajeros_hora        DECIMAL(10,2),
    pasajeros_atendidos          INT,
    espera_promedio_min          DECIMAL(5,2),
    espera_maxima_min            DECIMAL(5,2),
    pasajeros_sin_abordar_al_cierre INT,
    codigo_estacion              VARCHAR(3),
    nombre_estacion              VARCHAR(100),
    escenario                    VARCHAR(20),
    trenes_por_hora              DECIMAL(5,2),
    capacidad_hora               DECIMAL(10,2),
    pct_saturacion                DECIMAL(6,3)
);
GO

--=================================================
-- CARGAR CON BULK INSERT
--=================================================
BULK INSERT staging_simulacion
FROM 'D:\PowerBI\Proyecto\Project2\metro-lima-analysis\data\processed\resultados_simulacion_escenarios.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);
GO

--=================================================
-- TRANSFORMAR Y CARGAR A LA TABLA FINAL
--=================================================

INSERT INTO fact_simulacion_escenarios (
    id_estacion, hora, escenario, intervalo_trenes_min,
    lambda_pasajeros_hora, pasajeros_atendidos, espera_promedio_min,
    espera_maxima_min, pasajeros_sin_abordar, trenes_por_hora,
    capacidad_hora, pct_saturacion
)
SELECT 
    e.id_estacion,
    s.hora,
    s.escenario,
    s.intervalo_trenes_min,
    s.lambda_pasajeros_hora,
    s.pasajeros_atendidos,
    s.espera_promedio_min,
    s.espera_maxima_min,
    s.pasajeros_sin_abordar_al_cierre,
    s.trenes_por_hora,
    s.capacidad_hora,
    s.pct_saturacion
FROM staging_simulacion s
INNER JOIN dim_estacion e 
    ON s.codigo_estacion = e.codigo_estacion;
GO

-- VERIFICACIÓN Y LIMPIEZA

SELECT COUNT(*) FROM fact_simulacion_escenarios; 

DROP TABLE staging_simulacion;
