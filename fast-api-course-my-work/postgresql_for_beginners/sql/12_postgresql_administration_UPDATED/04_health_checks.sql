-- Oblast 12, lekcija 04: read-only dijagnostika Brightwater baze.
-- Pokreni nad brightwater_postgresql_practice na PostgreSQL 19 portu 5433.
-- Ne kreira objekte i ne menja podatke; repair demonstracija je u posebnom TEMP SQL fajlu.

-- @block 1: Identitet konekcije i transakcije
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version,
    current_setting('transaction_read_only') AS transaction_read_only;

-- @block 2: Veličina baze i kumulativni operativni brojači
SELECT
    datname AS database_name,
    numbackends AS current_connections,
    xact_commit AS committed_transactions_since_stats_reset,
    xact_rollback AS rolled_back_transactions_since_stats_reset,
    deadlocks AS deadlocks_since_stats_reset,
    temp_files AS temporary_files_since_stats_reset,
    pg_size_pretty(pg_database_size(datname)) AS database_size,
    stats_reset
FROM pg_stat_database
WHERE datname = current_database();

-- @block 3: Procene aktivnosti, vacuum-a i analyze-a po tabeli
SELECT
    schemaname,
    relname AS table_name,
    n_live_tup AS estimated_live_rows,
    n_dead_tup AS estimated_dead_rows,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY relname;

-- @block 4: Constraint-i koji još nisu validirani nad svim postojećim redovima
SELECT
    conrelid::regclass AS table_name,
    conname AS constraint_name,
    contype AS constraint_type,
    convalidated
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND NOT convalidated
ORDER BY table_name, constraint_name;

-- @block 5: Egzaktni brojevi nekoliko kritičnih kursnih tabela
SELECT
    (SELECT count(*) FROM customers) AS customers,
    (SELECT count(*) FROM orders) AS orders,
    (SELECT count(*) FROM products) AS products,
    (SELECT count(*) FROM stores) AS stores,
    (SELECT max(order_date) FROM orders) AS latest_order_date;

-- @block 6: Ciljane provere FK veza i poznatih Brightwater CHECK pravila
SELECT
    'orders.customer_id_without_customer'::text AS check_name,
    count(*)::bigint AS violation_count
FROM orders AS o
WHERE o.customer_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM customers AS c
      WHERE c.customer_id = o.customer_id
  )
UNION ALL
SELECT
    'order_items.order_id_without_order',
    count(*)
FROM order_items AS oi
WHERE NOT EXISTS (
    SELECT 1
    FROM orders AS o
    WHERE o.order_id = oi.order_id
)
UNION ALL
SELECT
    'order_items.product_id_without_product',
    count(*)
FROM order_items AS oi
WHERE NOT EXISTS (
    SELECT 1
    FROM products AS p
    WHERE p.product_id = oi.product_id
)
UNION ALL
SELECT
    'products.unit_price_not_positive',
    count(*)
FROM products
WHERE unit_price <= 0
UNION ALL
SELECT
    'order_items.quantity_not_positive',
    count(*)
FROM order_items
WHERE quantity <= 0
ORDER BY check_name;

-- @block 7: Da li je amcheck dostupan, i da li je instaliran u ovoj bazi
SELECT
    name,
    default_version,
    installed_version
FROM pg_available_extensions
WHERE name = 'amcheck';
