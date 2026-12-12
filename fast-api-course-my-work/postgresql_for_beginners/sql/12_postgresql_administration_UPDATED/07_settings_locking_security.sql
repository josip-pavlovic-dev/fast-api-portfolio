-- Oblast 12, lekcija 07: read-only provera podešavanja, privilegija i lock dijagnostike.
-- Pokreni kroz 18_postgresql_settings_locking_security.sh ili u Brightwater
-- transakciji REPEATABLE READ READ ONLY na PostgreSQL 19 portu 5433.
-- Ovaj fajl ne izvršava DDL ili DML.

-- @block 1: Zaštita od pogrešne baze, porta, servera ili transakcionog režima
DO $preflight$
BEGIN
    IF current_database() <> 'brightwater_postgresql_practice'
       OR current_setting('port') <> '5433'
       OR (current_setting('server_version_num')::integer / 10000) <> 19
       OR current_setting('transaction_read_only') <> 'on' THEN
        RAISE EXCEPTION
            'Očekivan je Brightwater PostgreSQL 19/5433 u READ ONLY transakciji; baza=%, port=%, verzija=%, read_only=%',
            current_database(),
            current_setting('port'),
            current_setting('server_version'),
            current_setting('transaction_read_only');
    END IF;
END
$preflight$;

-- @block 2: Identitet konekcije i efektivni read-only režim
SELECT
    current_database() AS database_name,
    current_user AS role_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version,
    current_setting('transaction_isolation') AS transaction_isolation,
    current_setting('default_transaction_read_only') AS default_read_only,
    current_setting('transaction_read_only') AS transaction_read_only;

-- @block 3: Efektivne timeout i read-only postavke
SELECT
    name,
    setting,
    unit,
    context,
    source
FROM pg_settings
WHERE name IN (
    'lock_timeout',
    'statement_timeout',
    'idle_in_transaction_session_timeout',
    'transaction_timeout',
    'default_transaction_read_only'
)
ORDER BY name;

-- @block 4: Atributi trenutne role; pg_roles ne prikazuje password hash
SELECT
    rolname,
    rolsuper,
    rolcreaterole,
    rolcreatedb,
    rolreplication,
    rolbypassrls
FROM pg_roles
WHERE rolname = current_user;

-- @block 5: Efektivne privilegije na bazi, šemi i postojećoj Brightwater tabeli
SELECT
    current_user AS role_name,
    has_database_privilege(current_user, current_database(), 'CONNECT')
        AS can_connect,
    has_database_privilege(current_user, current_database(), 'CREATE')
        AS can_create_schema,
    has_schema_privilege(current_user, 'public', 'USAGE')
        AS can_use_public_schema,
    has_schema_privilege(current_user, 'public', 'CREATE')
        AS can_create_in_public,
    has_table_privilege(current_user, 'public.products', 'SELECT')
        AS can_select_products,
    has_table_privilege(current_user, 'public.products', 'INSERT')
        AS can_insert_products;

-- @block 6: TLS za trenutni backend; Unix socket konekcija obično prikazuje ssl=false
SELECT
    ssl,
    version,
    cipher
FROM pg_stat_ssl
WHERE pid = pg_backend_pid();

-- @block 7: Sažetak lock-ova koje drži ili čeka trenutni backend
SELECT
    locktype,
    mode,
    granted,
    count(*) AS lock_count
FROM pg_locks
WHERE pid = pg_backend_pid()
GROUP BY locktype, mode, granted
ORDER BY locktype, mode, granted;

-- @block 8: Broj sesija ove baze koje trenutno čekaju na blokirajući lock
SELECT
    count(*) AS blocked_sessions
FROM pg_stat_activity AS activity
WHERE activity.datname = current_database()
  AND cardinality(pg_blocking_pids(activity.pid)) > 0;
