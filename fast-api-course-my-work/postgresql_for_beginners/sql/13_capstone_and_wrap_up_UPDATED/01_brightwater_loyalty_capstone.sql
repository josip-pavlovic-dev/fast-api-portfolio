-- Oblast 13, lekcija 01: Brightwater loyalty capstone.
-- Pokreni u brightwater_restore_capstone_13_01 na PostgreSQL 19/5433.
-- Ovaj fajl kreira trajni view samo u restore kopiji, nikad u izvornom Brightwater-u.
-- U psql-u ga pokreće 22_postgresql_brightwater_loyalty_capstone.txt.

-- @block target_guard
DO $target_guard$
BEGIN
    IF current_database() <> 'brightwater_restore_capstone_13_01'
       OR current_setting('port') <> '5433'
       OR current_setting('server_version_num')::integer / 10000 <> 19
       OR current_setting('transaction_read_only') <> 'off'
       OR to_regnamespace('public') IS NULL
    THEN
        RAISE EXCEPTION
            'Očekivan je brightwater_restore_capstone_13_01/public, PostgreSQL 19/5433, read-write; baza=%, šema=%, port=%, verzija=%, read_only=%',
            current_database(),
            current_schema(),
            current_setting('port'),
            current_setting('server_version_num'),
            current_setting('transaction_read_only');
    END IF;
END
$target_guard$;

-- @block top_15_lifetime_spend
WITH lifetime_spend AS (
    SELECT
        o.customer_id,
        count(DISTINCT o.order_id) AS order_count,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend,
        max(o.order_date) AS last_order_date
    FROM public.orders AS o
    JOIN public.order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    s.order_count,
    round(s.spend, 2) AS spend,
    s.last_order_date,
    ntile(4) OVER (
        ORDER BY s.spend DESC, c.customer_id
    ) AS spend_quartile
FROM lifetime_spend AS s
JOIN public.customers AS c
  ON c.customer_id = s.customer_id
ORDER BY s.spend DESC, c.customer_id
LIMIT 15;

-- @block current_tier_summary
WITH lifetime_spend AS (
    SELECT
        o.customer_id,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
    FROM public.orders AS o
    JOIN public.order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT
    coalesce(c.loyalty_tier, '(no tier)') AS current_tier,
    count(*) AS customers,
    round(avg(s.spend), 2) AS avg_spend
FROM lifetime_spend AS s
JOIN public.customers AS c
  ON c.customer_id = s.customer_id
GROUP BY c.loyalty_tier
ORDER BY avg(s.spend) DESC, current_tier;

-- @block proposed_tiers_4000_1500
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
SELECT
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS proposed_tier,
    count(*) AS customers,
    round(avg(spend), 2) AS avg_spend,
    round(min(spend), 2) AS minimum_spend,
    round(max(spend), 2) AS maximum_spend
FROM recent_spend
GROUP BY proposed_tier
ORDER BY avg_spend DESC;

-- @block recent_spend_overall_summary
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
SELECT
    count(*) AS recent_customers,
    round(sum(spend), 2) AS aggregate_spend_total,
    round(avg(spend), 2) AS average_spend_per_customer,
    round(min(spend), 2) AS minimum_spend,
    round(max(spend), 2) AS maximum_spend
FROM recent_spend;

-- @block sensitivity_gold_3500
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
SELECT
    CASE
        WHEN spend >= 3500 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS proposed_tier,
    count(*) AS customers,
    round(avg(spend), 2) AS avg_spend
FROM recent_spend
GROUP BY proposed_tier
ORDER BY avg_spend DESC;

-- @block create_loyalty_proposal_view
CREATE OR REPLACE VIEW public.v_loyalty_proposal AS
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
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.loyalty_tier AS current_tier,
    CASE
        WHEN s.spend >= 4000 THEN 'Gold'
        WHEN s.spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    round(s.spend, 2) AS spend
FROM recent_spend AS s
JOIN public.customers AS c
  ON c.customer_id = s.customer_id;

-- @block tier_transition_matrix
SELECT
    coalesce(current_tier, '(no tier)') AS current_tier,
    new_tier,
    count(*) AS customers
FROM public.v_loyalty_proposal
GROUP BY current_tier, new_tier
ORDER BY current_tier, new_tier;

-- @block validate_loyalty_proposal_view
SELECT
    count(*) AS proposal_rows,
    round(sum(spend), 2) AS rounded_view_spend_total,
    count(*) FILTER (WHERE new_tier = 'Gold') AS gold_customers,
    count(*) FILTER (WHERE new_tier = 'Silver') AS silver_customers,
    count(*) FILTER (WHERE new_tier = 'Bronze') AS bronze_customers
FROM public.v_loyalty_proposal;
