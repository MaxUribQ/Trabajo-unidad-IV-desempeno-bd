--antes filtro con funcion sobre la columna, SELECT *
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ventas
WHERE EXTRACT(YEAR FROM fecha_venta) = 2025
  AND EXTRACT(MONTH FROM fecha_venta) = 6;

--despues filtro por rango, solo columnas necesarias
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, idcliente, importe FROM ventas
WHERE fecha_venta >= DATE '2025-06-01'
  AND fecha_venta <  DATE '2025-07-01';

-- Estadisticas antes de actualizar
SELECT relname, n_live_tup, last_analyze, last_autoanalyze
FROM pg_stat_user_tables WHERE relname = 'ventas';

ANALYZE ventas;

--estadisticas despues
SELECT relname, n_live_tup, last_analyze, last_autoanalyze
FROM pg_stat_user_tables WHERE relname = 'ventas';

--consulta reescrita con estadisticas nuevas
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, idcliente, importe FROM ventas
WHERE fecha_venta >= DATE '2025-06-01'
  AND fecha_venta <  DATE '2025-07-01';