-- Migracija 13_02_001: loyalty indeks i customers.new_tier.
-- Izvrši samo nakon preflight-a i backup-a pre migracije.
-- Mora se pokrenuti u jednoj transakciji nad brightwater_restore_handover_13_02.

-- @block migration_history_table
CREATE TABLE IF NOT EXISTS public.course_migration_history (
    version text PRIMARY KEY,
    description text NOT NULL,
    applied_at timestamptz NOT NULL DEFAULT clock_timestamp()
);

-- @block migration_guard
DO $migration_guard$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM public.course_migration_history
        WHERE version = '13_02_001'
    )
    THEN
        RAISE EXCEPTION
            'Migracija 13_02_001 je već evidentirana; proveri postojeću bazu umesto ponovnog izvršavanja';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND table_name = 'customers'
          AND column_name = 'new_tier'
    )
    THEN
        RAISE EXCEPTION
            'customers.new_tier postoji bez evidencije 13_02_001; zaustavi se i ručno proveri stanje';
    END IF;

    IF to_regclass('public.ix_orders_order_date_customer_id') IS NOT NULL
    THEN
        RAISE EXCEPTION
            'Namenski loyalty indeks već postoji bez evidencije 13_02_001; proveri definiciju pre nastavka';
    END IF;
END
$migration_guard$;

-- @block create_loyalty_index
CREATE INDEX ix_orders_order_date_customer_id
ON public.orders (order_date, customer_id);

-- @block analyze_orders
ANALYZE public.orders;

-- @block refresh_loyalty_view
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

-- @block add_new_tier_column
ALTER TABLE public.customers
    ADD COLUMN new_tier text,
    ADD CONSTRAINT customers_new_tier_check
        CHECK (
            new_tier IS NULL
            OR new_tier IN ('Gold', 'Silver', 'Bronze')
        );

-- @block backfill_new_tier
UPDATE public.customers AS c
SET new_tier = v.new_tier
FROM public.v_loyalty_proposal AS v
WHERE v.customer_id = c.customer_id;

-- @block migration_postcondition
DO $migration_postcondition$
DECLARE
    total_customers bigint;
    classified_customers bigint;
    null_customers bigint;
    proposal_rows bigint;
    constraint_is_valid boolean;
    index_is_valid boolean;
BEGIN
    SELECT count(*) INTO total_customers
    FROM public.customers;

    SELECT count(*) INTO classified_customers
    FROM public.customers
    WHERE new_tier IS NOT NULL;

    SELECT count(*) INTO null_customers
    FROM public.customers
    WHERE new_tier IS NULL;

    SELECT count(*) INTO proposal_rows
    FROM public.v_loyalty_proposal;

    SELECT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'public.customers'::regclass
          AND conname = 'customers_new_tier_check'
          AND convalidated
    ) INTO constraint_is_valid;

    SELECT EXISTS (
        SELECT 1
        FROM pg_index
        WHERE indexrelid = 'public.ix_orders_order_date_customer_id'::regclass
          AND indisvalid
          AND indisready
    ) INTO index_is_valid;

    IF total_customers <> classified_customers + null_customers
       OR proposal_rows <> classified_customers
       OR NOT constraint_is_valid
       OR NOT index_is_valid
    THEN
        RAISE EXCEPTION
            'Migracioni postuslov nije ispunjen: total=%, classified=%, proposal=%, constraint_valid=%, index_valid=%',
            total_customers,
            classified_customers,
            proposal_rows,
            constraint_is_valid,
            index_is_valid;
    END IF;
END
$migration_postcondition$;

-- @block record_migration
INSERT INTO public.course_migration_history (version, description)
VALUES (
    '13_02_001',
    'Dodaje loyalty indeks, customers.new_tier i v_loyalty_proposal'
);
