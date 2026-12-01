-- Oblast 09, lekcija 05: COUNT, SUM, AVG, MIN i MAX
-- Teorija: ../../../09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/05_aggregate_functions_COUNT_SUM_AVG_MIN_and_MAX.sql

-- @block Vežba 1: Sažetak svih linija stavki
SELECT
    COUNT(*) AS order_lines,
    SUM(quantity) AS units,
    ROUND(SUM(quantity * unit_price * (1 - discount)), 2) AS sales,
    ROUND(AVG(unit_price), 2) AS average_line_price,
    MIN(unit_price) AS minimum_line_price,
    MAX(unit_price) AS maximum_line_price
FROM order_items;

-- Očekivano: 6826 linija, 17067 jedinica, prodaja 1135477.02,
-- prosečna cena linije 67.33, minimum 12, maksimum 899.
-- Transkript navodi maksimum 809; u ovoj radnoj kopiji MAX(unit_price) je 899.

-- @block Vežba 1: Prosek po redu naspram ponderisanog iznosa po jedinici
SELECT
    AVG(unit_price) AS average_line_price,
    SUM(quantity * unit_price * (1 - discount)) / SUM(quantity) AS weighted_paid_per_unit
FROM order_items;

-- Očekivano: približno 67.33 po redu i 66.53 po jedinici.

-- @block Vežba 2: AVG ignoriše NULL veličine prodavnica
SELECT
    COUNT(*) AS store_rows,
    COUNT(sq_ft) AS sizes_present,
    SUM(sq_ft) AS known_square_feet,
    AVG(sq_ft) AS average_known_size,
    SUM(sq_ft) / 6.0 AS total_divided_by_six
FROM stores;

-- Očekivano: 6 redova, 5 poznatih veličina, zbir 57000,
-- prosek poznatih veličina 11400, a zbir podeljen sa 6 je 9500.

-- @block Vežba 2: Pronađi prodavnicu sa nedostajućom površinom
SELECT store_id, store_name, sq_ft
FROM stores
WHERE sq_ft IS NULL;

-- Očekivano: Brightwater Chicago. NULL nije isto što i površina 0.

-- @block Vežba 3: Porudžbine sa kupcem i jedinstveni kupci u orders
SELECT
    COUNT(*) AS all_orders,
    COUNT(customer_id) AS orders_with_customer,
    COUNT(DISTINCT customer_id) AS unique_customers_in_orders
FROM orders;

-- Očekivano: 3413 ukupnih porudžbina, 2941 sa customer_id,
-- 496 različitih nenultih customer_id vrednosti.

-- @block Vežba 4: Prodate jedinice i prosečan popust za proizvod 7
SELECT
    p.product_id,
    p.product_name,
    COUNT(*) AS order_lines,
    SUM(oi.quantity) AS units_sold,
    AVG(oi.discount) AS average_discount_fraction,
    ROUND(AVG(oi.discount) * 100, 2) AS average_discount_percent
FROM order_items AS oi
INNER JOIN products AS p
    ON p.product_id = oi.product_id
WHERE p.product_id = 7
GROUP BY p.product_id, p.product_name;

-- Očekivano: Dutch Oven 6qt, 89 linija, 199 jedinica,
-- prosek popusta po liniji oko 2.08%.

-- @block Vežba 4: Ponderisani popust po jedinici za proizvod 7
SELECT
    SUM(quantity * discount) / SUM(quantity) AS weighted_discount_fraction,
    ROUND(100.0 * SUM(quantity * discount) / SUM(quantity), 2) AS weighted_discount_percent
FROM order_items
WHERE product_id = 7;

-- Očekivano: približno 0.01658, odnosno 1.66%; ovo nije prosek po liniji.

-- @block Vežba 5: Agregati nad praznim ulazom
SELECT
    COUNT(*) AS row_count,
    COUNT(value) AS non_null_count,
    SUM(value) AS sum_value,
    AVG(value) AS average_value,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value,
    TOTAL(value) AS sqlite_total
FROM (
    SELECT 1 AS value
    WHERE 0
);

-- Jedan agregatni rezultatni red se i dalje vraća:
-- COUNT(*) i COUNT(value) su 0; SUM/AVG/MIN/MAX su NULL; TOTAL je 0.0.
