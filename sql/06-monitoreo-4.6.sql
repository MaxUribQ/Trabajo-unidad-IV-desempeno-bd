-- el tamaño de la base de datos y de las tablas
SELECT pg_size_pretty(pg_database_size(current_database())) AS tamano_bd;
SELECT relname, pg_size_pretty(pg_total_relation_size(relid)) AS total,
       pg_size_pretty(pg_indexes_size(relid)) AS indices
FROM pg_stat_user_tables ORDER BY pg_total_relation_size(relid) DESC;

--conexiones
SELECT count(*) AS conexiones_actuales,
       (SELECT setting::int FROM pg_settings WHERE name = 'max_connections') AS max_conexiones
FROM pg_stat_activity;

--throughput, cache y errores
SELECT xact_commit, xact_rollback, deadlocks, temp_files,
       blks_read, blks_hit,
       round(100.0 * blks_hit / NULLIF(blks_hit + blks_read, 0), 2) AS cache_hit_pct
FROM pg_stat_database WHERE datname = current_database();

--las consultas activas y bloqueos
SELECT pid, state, now() - query_start AS duracion, wait_event_type, left(query, 60) AS consulta
FROM pg_stat_activity WHERE datname = current_database() AND state <> 'idle';

-- los escaneos e indices
SELECT relname, seq_scan, idx_scan, n_live_tup, n_dead_tup
FROM pg_stat_user_tables WHERE relname = 'ventas';
SELECT indexrelname, idx_scan FROM pg_stat_user_indexes WHERE relname = 'ventas' ORDER BY idx_scan DESC;