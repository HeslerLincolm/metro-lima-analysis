-- ============================================
-- TABLA DIMENSIÓN: Estación
-- ============================================
CREATE TABLE dim_estacion(
id_estacion INT IDENTITY(1,1) PRIMARY KEY,
codigo_estacion VARCHAR(3) NOT NULL,
nombre_estacion VARCHAR(100) NOT NULL,
CONSTRAINT UQ_codigo_estacion UNIQUE(codigo_estacion)
);
GO

-- ============================================
-- TABLA DIMENSIÓN: Tipo de Pase
-- ============================================
CREATE TABLE dim_tipo_pase(
id_tipo_pase INT IDENTITY(1,1) PRIMARY KEY,
codigo_pase VARCHAR(100) NOT NULL,
descripcion_pase VARCHAR(100) NOT NULL,
CONSTRAINT UQ_codigo_pase UNIQUE(codigo_pase)
);
GO

-- ============================================
-- TABLA DE AFLUENCIA
-- ============================================
CREATE TABLE fact_afluencia (
    id_afluencia BIGINT IDENTITY(1,1) PRIMARY KEY,
    id_estacion INT NOT NULL,
    id_tipo_pase INT NOT NULL,
    fecha DATE NOT NULL,
    anio SMALLINT NOT NULL,
    periodo INT NOT NULL,
    rango_horario VARCHAR(20) NOT NULL,     
    hora_inicio TINYINT NULL,               
    hora_fin TINYINT NULL,
    tipo_pasajero VARCHAR(50) NOT NULL,
    tipo_tarifa VARCHAR(50) NOT NULL,
    numero_pasajeros INT NOT NULL,

    CONSTRAINT FK_afluencia_estacion 
        FOREIGN KEY (id_estacion) REFERENCES dim_estacion(id_estacion),
    CONSTRAINT FK_afluencia_tipopase 
        FOREIGN KEY (id_tipo_pase) REFERENCES dim_tipo_pase(id_tipo_pase),
    CONSTRAINT CK_numero_pasajeros_positivo 
        CHECK (numero_pasajeros >= 0)
);
GO

-- ============================================
-- ÍNDICES DE OPTIMIZACIÓN
-- ============================================
CREATE INDEX IX_fact_afluencia_estacion_hora 
ON fact_afluencia (id_estacion, hora_inicio, fecha)
INCLUDE (numero_pasajeros, rango_horario);
GO