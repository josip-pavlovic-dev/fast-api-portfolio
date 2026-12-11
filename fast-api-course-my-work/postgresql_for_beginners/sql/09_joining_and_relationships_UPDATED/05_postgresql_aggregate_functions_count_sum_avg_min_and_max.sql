-- Oblast 09, lekcija 05: COUNT, SUM, AVG, MIN i MAX
-- Teorija: ../../09_joining_and_relationships_UPDATED/05_postgresql_aggregate_functions_count_sum_avg_min_and_max.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi bazu, port i PostgreSQL verziju
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Sažetak svih linija stavki
SELECT
    COUNT(*) AS order_lines,
    SUM(oi.quantity) AS units,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2) AS sales_after_discount,
    ROUND(AVG(oi.unit_price), 2) AS average_line_price,
    MIN(oi.unit_price) AS minimum_line_price,
    MAX(oi.unit_price) AS maximum_line_price,
    pg_typeof(COUNT(*)) AS count_type,
    pg_typeof(SUM(oi.quantity)) AS sum_quantity_type,
    pg_typeof(AVG(oi.quantity)) AS average_quantity_type
FROM public.order_items AS oi;
-- U proveravanoj kopiji: 6826 linija, 17067 jedinica, prodaja 1135477.02,
-- prosek po liniji 67.33, minimum 12.00, maksimum 899.00.
-- COUNT je bigint, SUM(integer) je bigint, a AVG(integer) je numeric.

-- @block Prosek cene po liniji naspram ponderisanog iznosa po jedinici
SELECT
    AVG(oi.unit_price) AS average_line_price,
    SUM(oi.quantity * oi.unit_price * (1 - oi.discount))
        / SUM(oi.quantity) AS weighted_paid_per_unit
FROM public.order_items AS oi;
-- U proveravanoj kopiji: približno 67.32935 po liniji i 66.53056 po jedinici.

-- @block Celobrojno deljenje naspram AVG(integer)
SELECT
    SUM(oi.quantity) / COUNT(*) AS integer_quotient,
    AVG(oi.quantity) AS numeric_average,
    pg_typeof(SUM(oi.quantity) / COUNT(*)) AS quotient_type,
    pg_typeof(AVG(oi.quantity)) AS average_type
FROM public.order_items AS oi;
-- SUM(quantity)/COUNT(*) je bigint količnik 2; AVG(quantity) je numeric oko 2.500293.

-- @block AVG ignoriše NULL veličine prodavnica
SELECT
    COUNT(*) AS store_rows,
    COUNT(s.sq_ft) AS sizes_present,
    SUM(s.sq_ft) AS known_square_feet,
    AVG(s.sq_ft) AS average_known_size,
    SUM(s.sq_ft) / 6::numeric AS total_divided_by_six
FROM public.stores AS s;
-- U proveravanoj kopiji: 6 redova, 5 poznatih veličina, zbir 57000,
-- prosek poznatih veličina 11400, a zbir podeljen sa 6 je 9500.

-- @block Pronađi prodavnicu sa nedostajućom površinom
SELECT
    s.store_id,
    s.store_name,
    s.sq_ft
FROM public.stores AS s
WHERE s.sq_ft IS NULL;
-- U proveravanoj kopiji: Brightwater Chicago. NULL nije isto što i površina 0.

-- @block Porudžbine sa kupcem i različiti kupci u orders
SELECT
    COUNT(*) AS all_orders,
    COUNT(o.customer_id) AS orders_with_customer,
    COUNT(DISTINCT o.customer_id) AS unique_customers_in_orders
FROM public.orders AS o;
-- U proveravanoj kopiji: 3413 ukupno, 2941 sa customer_id, 496 različitih kupaca.

-- @block Prodate jedinice i prosek popusta za proizvod 7
SELECT
    p.product_id,
    p.product_name,
    COUNT(*) AS order_lines,
    SUM(oi.quantity) AS units_sold,
    AVG(oi.discount) AS average_discount_fraction,
    ROUND(AVG(oi.discount) * 100, 2) AS average_discount_percent,
    SUM(oi.quantity * oi.discount) / SUM(oi.quantity) AS weighted_discount_fraction
FROM public.order_items AS oi
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id
WHERE p.product_id = 7
GROUP BY p.product_id, p.product_name;
-- Dutch Oven 6qt: 89 linija, 199 jedinica, prosek popusta po liniji oko 2.08%,
-- ponderisani prosek popusta po jedinici oko 1.66%.

-- @block Agregati nad praznim ulazom
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_count,
    SUM(value) AS sum_value,
    AVG(value) AS average_value,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value
FROM (
    SELECT NULL::numeric AS value
    WHERE FALSE
) AS empty_input;
-- Jedan agregatni rezultatni red: COUNT vrednosti su 0, ostali agregati su NULL.

-- @block Agregati nad dva reda čije su vrednosti NULL
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_count,
    SUM(value) AS sum_value,
    AVG(value) AS average_value,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value
FROM (
    VALUES (NULL::numeric), (NULL::numeric)
) AS all_null_input(value);
-- COUNT(*) je 2, COUNT(value) je 0, a ostali agregati nad value su NULL.
