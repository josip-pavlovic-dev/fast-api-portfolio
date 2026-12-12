-- Oblast 13, lekcija 02: preflight i health provere za Brightwater handover.
-- Izvrši samo u brightwater_restore_handover_13_02 na PostgreSQL 19/5433.
-- Izvor brightwater_postgresql_practice ostaje read-only.
-- CLI redosled: ../playground/cli/23_postgresql_brightwater_healthy_handover.txt

-- @block target_guard
DO $target_guard$
BEGIN
    IF current_database() <> 'brightwater_restore_handover_13_02'
       OR current_setting('port') <> '5433'
       OR current_setting('server_version_num')::integer / 10000 <> 19
       OR current_setting('transaction_read_only') <> 'off'
       OR to_regnamespace('public') IS NULL
       OR to_regclass('public.customers') IS NULL
       OR to_regclass('public.orders') IS NULL
       OR to_regclass('public.order_items') IS NULL
    THEN
        RAISE EXCEPTION
            'Očekivan je brightwater_restore_handover_13_02/public, PostgreSQL 19/5433, read-write; baza=%, šema=%, port=%, verzija=%, read_only=%',
            current_database(),
            current_schema(),
            current_setting('port'),
            current_setting('server_version_num'),
            current_setting('transaction_read_only');
    END IF;
END
$target_guard$;

-- @block baseline_counts
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version,
    current_setting('transaction_read_only') AS transaction_read_only,
    (SELECT count(*) FROM public.customers) AS customers,
    (SELECT count(*) FROM public.orders) AS orders,
    (SELECT count(*) FROM public.order_items) AS order_items,
    (SELECT max(order_date) FROM public.orders) AS latest_order_date;

-- @block baseline_guard
DO $baseline_guard$
DECLARE
    customer_rows bigint;
    order_rows bigint;
    order_item_rows bigint;
    latest_order_date date;
BEGIN
    SELECT count(*) INTO customer_rows FROM public.customers;
    SELECT count(*) INTO order_rows FROM public.orders;
    SELECT count(*) INTO order_item_rows FROM public.order_items;
    SELECT max(order_date) INTO latest_order_date FROM public.orders;

    IF customer_rows <> 500
       OR order_rows <> 3413
       OR order_item_rows <> 6826
       OR latest_order_date <> date '2026-10-31'
    THEN
        RAISE EXCEPTION
            'Neočekivan Brightwater snapshot: customers=%, orders=%, order_items=%, latest_order_date=%',
            customer_rows,
            order_rows,
            order_item_rows,
            latest_order_date;
    END IF;
END
$baseline_guard$;

-- @block fk_health_checks
SELECT
    'orders.customer_id_without_customer'::text AS check_name,
    count(*)::bigint AS violation_count
FROM public.orders AS o
WHERE o.customer_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM public.customers AS c
      WHERE c.customer_id = o.customer_id
  )
UNION ALL
SELECT
    'orders.store_id_without_store',
    count(*)
FROM public.orders AS o
WHERE o.store_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM public.stores AS s
      WHERE s.store_id = o.store_id
  )
UNION ALL
SELECT
    'order_items.order_id_without_order',
    count(*)
FROM public.order_items AS oi
WHERE NOT EXISTS (
    SELECT 1 FROM public.orders AS o
    WHERE o.order_id = oi.order_id
)
UNION ALL
SELECT
    'order_items.product_id_without_product',
    count(*)
FROM public.order_items AS oi
WHERE NOT EXISTS (
    SELECT 1 FROM public.products AS p
    WHERE p.product_id = oi.product_id
)
ORDER BY check_name;

-- @block unvalidated_constraints
SELECT
    conrelid::regclass AS table_name,
    conname AS constraint_name,
    contype AS constraint_type
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND conrelid IN (
      'public.customers'::regclass,
      'public.orders'::regclass,
      'public.order_items'::regclass
  )
  AND contype IN ('c', 'f', 'p', 'u')
  AND NOT convalidated
ORDER BY table_name, constraint_name;

-- @block loyalty_query_plan_before
EXPLAIN (COSTS OFF)
WITH parameters AS (
    SELECT date '2026-10-31' AS as_of_date
),
recent_spend AS (
    SELECT
        o.customer_id,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
    FROM public.orders AS o
    JOIN public.order_items AS oi
      ON oi.order_id = o.order_id
    CROSS JOIN parameters AS p
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= (p.as_of_date - interval '12 months')::date
      AND o.order_date < p.as_of_date + 1
    GROUP BY o.customer_id
)
SELECT customer_id, spend
FROM recent_spend;

-- @block wal_settings
SELECT
    current_setting('wal_level') AS wal_level,
    current_setting('archive_mode') AS archive_mode,
    current_setting('synchronous_commit') AS synchronous_commit;
