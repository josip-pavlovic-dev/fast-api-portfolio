-- Pokreći samo nad bazom senior_learning, konekcijom PostgreSQL Senior Learning.
-- Posmatračke blokove možeš pokrenuti nezavisno; MVCC demonstracija zahteva dve sesije.

-- @block Potvrdi bazu, verziju i backend
SELECT
    current_database() AS database_name,
    current_user AS role_name,
    current_setting('server_version') AS server_version,
    pg_backend_pid() AS backend_pid;

-- @block Posmatraj sesije u ovoj bazi bez čitanja teksta njihovih upita
SELECT
    pid,
    backend_type,
    state,
    wait_event_type,
    wait_event,
    xact_start,
    query_start
FROM pg_stat_activity
WHERE datname = current_database()
  AND pid <> pg_backend_pid()
ORDER BY query_start NULLS LAST;

-- @block Postavi laboratorijsku tabelu za MVCC demonstraciju
CREATE SCHEMA IF NOT EXISTS senior_lab;

CREATE TABLE IF NOT EXISTS senior_lab.mvcc_demo (
    demo_key integer PRIMARY KEY,
    note text NOT NULL
);

INSERT INTO senior_lab.mvcc_demo (demo_key, note)
VALUES (1, 'committed original')
ON CONFLICT (demo_key) DO NOTHING;

-- @block Proveri trenutnu vrednost laboratorijskog reda
SELECT demo_key, note
FROM senior_lab.mvcc_demo
WHERE demo_key = 1;

-- @block Pregledaj približne statistike laboratorijske tabele
SELECT
    relname,
    n_live_tup,
    n_dead_tup,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze
FROM pg_stat_user_tables
WHERE schemaname = 'senior_lab'
ORDER BY relname;
