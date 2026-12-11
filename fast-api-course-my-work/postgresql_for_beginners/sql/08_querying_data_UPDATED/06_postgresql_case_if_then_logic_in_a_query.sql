-- Oblast 08, lekcija 06: CASE — uslovna logika u upitu
-- Teorija: ../../08_querying_data_UPDATED/06_postgresql_case_if_then_logic_in_a_query.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi ciljnu bazu i port
SELECT current_database() AS database, current_setting('port') AS port;

-- @block Klasifikacija proizvoda po tačnoj NUMERIC ceni
SELECT
    product_id,
    product_name,
    unit_price,
    CASE
        WHEN unit_price >= 150.00 THEN 'Premium'
        WHEN unit_price >= 50.00 THEN 'Mid-range'
        ELSE 'Budget'
    END AS price_band
FROM public.products
ORDER BY unit_price DESC, product_id ASC;
-- U trenutnoj kopiji: 60 proizvoda, 10 Premium, 18 Mid-range i 32 Budget.

-- @block Broj proizvoda po cenovnoj grupi
SELECT
    COUNT(*) AS all_products,
    COUNT(*) FILTER (WHERE unit_price >= 150.00) AS premium,
    COUNT(*) FILTER (
        WHERE unit_price >= 50.00 AND unit_price < 150.00
    ) AS mid_range,
    COUNT(*) FILTER (WHERE unit_price < 50.00) AS budget
FROM public.products;

-- @block Provera uključivih granica i NULL-a nad privremenim VALUES skupom
WITH sample_prices(price) AS (
    VALUES
        (49.99::numeric),
        (50.00::numeric),
        (149.99::numeric),
        (150.00::numeric),
        (NULL::numeric)
)
SELECT
    price,
    CASE
        WHEN price IS NULL THEN 'Unknown'
        WHEN price >= 150.00 THEN 'Premium'
        WHEN price >= 50.00 THEN 'Mid-range'
        ELSE 'Budget'
    END AS price_band
FROM sample_prices
ORDER BY price ASC NULLS LAST;

-- @block Namerno pogrešan redosled: širi uslov presreće Premium cene
SELECT
    product_id,
    product_name,
    unit_price,
    CASE
        WHEN unit_price >= 50.00 THEN 'Mid-range'
        WHEN unit_price >= 150.00 THEN 'Premium'
        ELSE 'Budget'
    END AS wrong_price_band
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;

-- @block Jednostavan CASE za status porudžbine i typed DATE filter
SELECT
    order_id,
    order_date,
    status,
    CASE status
        WHEN 'Delivered' THEN 'Done'
        WHEN 'Cancelled' THEN 'Problem'
        WHEN 'Returned' THEN 'Problem'
        ELSE 'In progress'
    END AS stage
FROM public.orders
WHERE order_date >= DATE '2026-10-25'
ORDER BY order_date, order_id;
-- U trenutnoj kopiji: 31 porudžbina, od 2026-10-25 do 2026-10-31.

-- @block Pretraživani CASE koji razdvaja nepoznate statuse
SELECT
    order_id,
    status,
    CASE
        WHEN status = 'Delivered' THEN 'Done'
        WHEN status IN ('Cancelled', 'Returned') THEN 'Problem'
        WHEN status IN ('Processing', 'Shipped') THEN 'In progress'
        ELSE 'Unknown status'
    END AS explicit_stage
FROM public.orders
WHERE order_date >= DATE '2026-10-25'
ORDER BY order_date, order_id;

-- @block Jednostavan CASE ne pronalazi NULL; searched CASE koristi IS NULL
SELECT
    CASE NULL::text
        WHEN NULL::text THEN 'matched'
        ELSE 'no match'
    END AS simple_case_null,
    CASE
        WHEN NULL::text IS NULL THEN 'matched'
        ELSE 'no match'
    END AS searched_case_null;
-- Rezultat: simple_case_null = 'no match', searched_case_null = 'matched'.

-- @block Bez ELSE, nepokrivene grane vraćaju NULL
SELECT
    store_id,
    store_name,
    sq_ft,
    CASE
        WHEN sq_ft >= 12000 THEN 'Large'
    END AS large_only
FROM public.stores
ORDER BY store_id;

-- @block Klasifikacija prodavnica, uključujući nedostajuću površinu
SELECT
    store_id,
    store_name,
    sq_ft,
    CASE
        WHEN sq_ft IS NULL THEN 'Unknown'
        WHEN sq_ft >= 12000 THEN 'Large'
        WHEN sq_ft >= 10000 THEN 'Medium'
        ELSE 'Small'
    END AS size_band
FROM public.stores
ORDER BY store_id;

-- @block COUNT(CASE) i FILTER broje uslovne redove
SELECT
    COUNT(*) AS all_products,
    COUNT(CASE WHEN unit_price >= 150.00 THEN 1 END) AS premium_case_count,
    COUNT(CASE WHEN unit_price >= 150.00 THEN 1 ELSE 0 END) AS incorrect_count,
    COUNT(*) FILTER (WHERE unit_price >= 150.00) AS premium_filter_count
FROM public.products;
-- Rezultat: 60, 10, 60, 10; COUNT broji i nulu jer nije NULL.

-- @block Prazan ulaz: COUNT vraća 0, SUM vraća NULL
SELECT
    COUNT(*) AS rows_in_empty_input,
    COUNT(*) FILTER (WHERE unit_price >= 150.00) AS premium_count,
    SUM(CASE WHEN unit_price >= 150.00 THEN 1 ELSE 0 END) AS sum_case_count,
    COALESCE(SUM(CASE WHEN unit_price >= 150.00 THEN 1 ELSE 0 END), 0)
        AS sum_case_count_or_zero
FROM public.products
WHERE unit_price < 0;
