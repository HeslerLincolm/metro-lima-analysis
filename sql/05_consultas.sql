-- ==========================================================
-- ALGUNAS CONSULTAS
-- ==========================================================

SELECT TOP 5 *FROM fact_afluencia

-- ¿Hay algún numero_pasajeros negativo?
SELECT COUNT(*) FROM fact_afluencia WHERE numero_pasajeros < 0;

-- Rango de fechas
SELECT MIN(fecha) AS fecha_minima, MAX(fecha) AS fecha_maxima FROM fact_afluencia;