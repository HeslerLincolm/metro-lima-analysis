-- ============================================
-- INSERTAR VALORES EN LAS TABLAS
-- ============================================

INSERT INTO dim_estacion (codigo_estacion, nombre_estacion) VALUES
('01', 'VILLA EL SALVADOR'),
('02', 'PARQUE INDUSTRIAL'),
('03', 'PUMACAHUA'),
('04', 'VILLA MARÍA'),
('05', 'MARÍA AUXILIADORA'),
('06', 'SAN JUAN'),
('07', 'ATOCONGO'),
('08', 'JORGE CHÁVEZ'),
('09', 'AYACUCHO'),
('10', 'LOS CABITOS'),
('11', 'ANGAMOS'),
('12', 'SAN BORJA SUR'),
('13', 'LA CULTURA'),
('14', 'NICOLÁS ARRIOLA'),
('15', 'GAMARRA'),
('16', 'MIGUEL GRAU'),
('17', 'EL ÁNGEL'),
('18', 'PRESBÍTERO MAESTRO'),
('19', 'CAJA DE AGUA'),
('20', 'PIRÁMIDE DEL SOL'),
('21', 'LOS JARDINES'),
('22', 'LOS POSTES'),
('23', 'SAN CARLOS'),
('24', 'SAN MARTÍN'),
('25', 'SANTA ROSA'),
('26', 'BAYOVAR');

INSERT INTO dim_tipo_pase (codigo_pase, descripcion_pase) VALUES
('00', 'Normal'),
('01', 'PNP'),
('02', 'BVP'),
('03', 'Concesionario'),
('04', 'Limp.'),
('05', 'AVP'),
('06', 'Proved'),
('07', 'Cliente'),
('08', 'Personas con discapacidad severa (Conadis)'),
('09', 'OSITRAN'),
('10', 'Empresa supervisora designada por OSITRAN'),
('11', 'ATU / MTC'),
('12', 'Otras entidades fiscalizadoras');