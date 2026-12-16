-- SIN INDICES
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas WHERE idcliente = 101;
EXPLAIN (ANALYZE, BUFFERS) SELECT id, importe FROM ventas
WHERE estado = 'Pagada' AND fecha_venta >= DATE '2025-06-01' AND fecha_venta < DATE '2025-07-01';

--costo de insercion SIN indices
CREATE TABLE ventas_ins (LIKE ventas INCLUDING DEFAULTS);
EXPLAIN (ANALYZE) INSERT INTO ventas_ins (idcliente, fecha_venta, importe, estado, ciudad)
SELECT idcliente, fecha_venta, importe, estado, ciudad FROM ventas;
TRUNCATE ventas_ins;

--crear INDICES
CREATE INDEX idx_ventas_cliente ON ventas(idcliente);
CREATE INDEX idx_ventas_estado_fecha ON ventas(estado, fecha_venta);
ANALYZE ventas;

-- CON los INDICES
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas WHERE idcliente = 101;
EXPLAIN (ANALYZE, BUFFERS) SELECT id, importe FROM ventas
WHERE estado = 'Pagada' AND fecha_venta >= DATE '2025-06-01' AND fecha_venta < DATE '2025-07-01';

-- Funcion vs rango con indice en fecha_venta
CREATE INDEX idx_ventas_fecha ON ventas(fecha_venta);
ANALYZE ventas;
EXPLAIN (ANALYZE, BUFFERS) SELECT id FROM ventas
WHERE EXTRACT(YEAR FROM fecha_venta) = 2025 AND EXTRACT(MONTH FROM fecha_venta) = 6;
EXPLAIN (ANALYZE, BUFFERS) SELECT id FROM ventas
WHERE fecha_venta >= DATE '2025-06-01' AND fecha_venta < DATE '2025-07-01';

-- Costo de insercion CON varios indices (3 indices mas)
CREATE INDEX t1 ON ventas_ins(idcliente);
CREATE INDEX t2 ON ventas_ins(estado, fecha_venta);
CREATE INDEX t3 ON ventas_ins(fecha_venta);
EXPLAIN (ANALYZE) INSERT INTO ventas_ins (idcliente, fecha_venta, importe, estado, ciudad)
SELECT idcliente, fecha_venta, importe, estado, ciudad FROM ventas;
DROP TABLE ventas_ins;

-- Tamaño de indices y tabla
SELECT indexrelname, pg_size_pretty(pg_relation_size(indexrelid)) AS tamano
FROM pg_stat_user_indexes WHERE relname = 'ventas';
SELECT pg_size_pretty(pg_relation_size('ventas')) AS tamano_tabla;