SELECT version();

-- Consulta por cliente (sin indice)
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ventas WHERE idcliente = 101;

-- Throughput acumulado
SELECT datname, xact_commit, xact_rollback, tup_inserted, tup_updated, tup_deleted
FROM pg_stat_database WHERE datname = current_database();

-- Sesiones
SELECT pid, usename, state, wait_event_type, wait_event, query
FROM pg_stat_activity WHERE datname = current_database();

-- Tamano
SELECT pg_size_pretty(pg_database_size(current_database())) AS tamano_bd,
       pg_size_pretty(pg_total_relation_size('ventas')) AS tamano_tabla_ventas;

-- Configuracion relevante
SHOW max_connections;
SHOW shared_buffers;