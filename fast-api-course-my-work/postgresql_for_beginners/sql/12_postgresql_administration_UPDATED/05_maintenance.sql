-- Oblast 12, lekcija 05: read-only pregled održavanja Brightwater baze.
-- Pokreni nad brightwater_postgresql_practice na PostgreSQL 19 portu 5433.
-- Ovaj fajl ne pokreće VACUUM, ANALYZE, DDL ili DML.
-- TEMP demonstracija za sql_learning nalazi se u 05_maintenance_temp_demo.sql.

-- @block 1: Identitet konekcije
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version,
    current_setting('transaction_read_only') AS transaction_read_only;

-- @block 2: Trenutne postavke vacuum-a i autovacuum-a
SELECT
    name,
    setting,
    unit,
    source
FROM pg_settings
WHERE name IN (
    'autovacuum',
    'track_counts',
    'autovacuum_naptime',
    'autovacuum_max_workers',
    'autovacuum_vacuum_threshold',
    'autovacuum_vacuum_scale_factor',
    'autovacuum_vacuum_max_threshold',
    'autovacuum_vacuum_insert_threshold',
    'autovacuum_vacuum_insert_scale_factor',
    'autovacuum_analyze_threshold',
    'autovacuum_analyze_scale_factor',
    'autovacuum_freeze_max_age'
)
ORDER BY name;

-- @block 3: Procene aktivnosti, vacuum-a, analyze-a i veličine tabela
SELECT
    schemaname,
    relname AS table_name,
    n_live_tup AS estimated_live_rows,
    n_dead_tup AS estimated_dead_rows,
    n_mod_since_analyze AS modifications_since_analyze,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze,
    pg_size_pretty(pg_relation_size(relid)) AS heap_size,
    pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(relid) DESC, relname;

-- @block 4: Trenutni napredak vacuum procesa u ovoj bazi
SELECT
    pid,
    relid::regclass AS relation_name,
    phase,
    heap_blks_scanned,
    heap_blks_total,
    heap_blks_vacuumed
FROM pg_stat_progress_vacuum
WHERE datname = current_database()
ORDER BY pid;
