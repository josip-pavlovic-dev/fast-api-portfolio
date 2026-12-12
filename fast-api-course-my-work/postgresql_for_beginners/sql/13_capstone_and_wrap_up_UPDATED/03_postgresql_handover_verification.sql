-- Oblast 13, lekcija 02: read-only provera migrirane baze ili restore testa.
-- Dozvoljeni ciljevi: brightwater_restore_handover_13_02 i imenovani restore testovi.

-- @block target_guard
DO $target_guard$
BEGIN
    IF current_database() !~ '^brightwater_restore_handover_13_02(_[A-Za-z0-9_]+)?$'
       OR current_setting('port') <> '5433'
       OR current_setting('server_version_num')::integer / 10000 <> 19
       OR to_regnamespace('public') IS NULL
    THEN
        RAISE EXCEPTION
            'Očekuje se handover restore baza sa public šemom na PostgreSQL 19/5433; baza=%, šema=%, port=%, verzija=%, read_only=%',
            current_database(),
            current_schema(),
            current_setting('port'),
            current_setting('server_version_num'),
            current_setting('transaction_read_only');
    END IF;
END
$target_guard$;

-- @block post_migration_row_counts
SELECT
    (SELECT count(*) FROM public.customers) AS customers,
    (SELECT count(*) FROM public.orders) AS orders,
    (SELECT count(*) FROM public.order_items) AS order_items;

-- @block migration_history
SELECT version, description, applied_at
FROM public.course_migration_history
ORDER BY applied_at, version;

-- @block tier_counts
SELECT
    coalesce(new_tier, '(NULL)') AS new_tier,
    count(*) AS customers
FROM public.customers
GROUP BY new_tier
ORDER BY new_tier NULLS FIRST;

-- @block proposal_summary
SELECT
    count(*) AS proposal_rows,
    round(sum(spend), 2) AS rounded_view_spend_total,
    count(*) FILTER (WHERE new_tier = 'Gold') AS gold_customers,
    count(*) FILTER (WHERE new_tier = 'Silver') AS silver_customers,
    count(*) FILTER (WHERE new_tier = 'Bronze') AS bronze_customers
FROM public.v_loyalty_proposal;

-- @block expected_result_guard
DO $expected_result_guard$
DECLARE
    customers_total bigint;
    customers_null bigint;
    customers_bronze bigint;
    customers_silver bigint;
    customers_gold bigint;
    proposals_total bigint;
BEGIN
    SELECT
        count(*),
        count(*) FILTER (WHERE new_tier IS NULL),
        count(*) FILTER (WHERE new_tier = 'Bronze'),
        count(*) FILTER (WHERE new_tier = 'Silver'),
        count(*) FILTER (WHERE new_tier = 'Gold')
    INTO
        customers_total,
        customers_null,
        customers_bronze,
        customers_silver,
        customers_gold
    FROM public.customers;

    SELECT count(*) INTO proposals_total
    FROM public.v_loyalty_proposal;

    IF customers_total <> 500
       OR customers_null <> 27
       OR customers_bronze <> 359
       OR customers_silver <> 103
       OR customers_gold <> 11
       OR proposals_total <> 473
    THEN
        RAISE EXCEPTION
            'Tier rezultati ne odgovaraju snapshot-u: total=%, NULL=%, Bronze=%, Silver=%, Gold=%, proposals=%',
            customers_total,
            customers_null,
            customers_bronze,
            customers_silver,
            customers_gold,
            proposals_total;
    END IF;
END
$expected_result_guard$;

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

-- @block customers_new_tier_constraint
SELECT conname, contype, convalidated
FROM pg_constraint
WHERE conrelid = 'public.customers'::regclass
  AND conname = 'customers_new_tier_check';

-- @block loyalty_index_definition
SELECT pg_get_indexdef(
    'public.ix_orders_order_date_customer_id'::regclass
) AS index_definition;

-- @block loyalty_query_plan_after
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
