-- Oblast 08, lekcija 06: CASE — uslovna logika u upitu
-- Teorija: ../../../08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/06_CASE_if_then_logic_in_a_query.sql

-- @block Klasifikuj proizvode; proveri veći prag pre manjeg
SELECT product_id, product_name, unit_price,
       CASE
           WHEN unit_price >= 150 THEN 'Premium'
           WHEN unit_price >= 50 THEN 'Mid-range'
           ELSE 'Budget'
       END AS price_band
FROM products
ORDER BY unit_price DESC, product_id;

-- @block Sažetak kategorija
SELECT price_band, COUNT(*) AS product_count
FROM (
    SELECT CASE
               WHEN unit_price >= 150 THEN 'Premium'
               WHEN unit_price >= 50 THEN 'Mid-range'
               ELSE 'Budget'
           END AS price_band
    FROM products
)
GROUP BY price_band
ORDER BY price_band;
-- Početna kopija: Budget 32, Mid-range 18, Premium 10.

-- @block Granične vrednosti i NULL u privremenim primerima
WITH examples(price) AS (
    VALUES (49.99), (50), (149.99), (150), (NULL)
)
SELECT price,
       CASE
           WHEN price IS NULL THEN 'Unknown'
           WHEN price >= 150 THEN 'Premium'
           WHEN price >= 50 THEN 'Mid-range'
           ELSE 'Budget'
       END AS price_band
FROM examples
ORDER BY price ASC NULLS LAST;

-- @block Namerno pogrešan redosled: >= 50 zahvati i sve vrednosti >= 150
SELECT product_id, product_name, unit_price,
       CASE
           WHEN unit_price >= 50 THEN 'Mid-range'
           WHEN unit_price >= 150 THEN 'Premium'
           ELSE 'Budget'
       END AS incorrect_band
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 5;

-- @block Jednostavan CASE za statuse porudžbina
SELECT order_id, order_date, status,
       CASE status
           WHEN 'Delivered' THEN 'Done'
           WHEN 'Cancelled' THEN 'Problem'
           WHEN 'Returned' THEN 'Problem'
           ELSE 'In progress'
       END AS stage
FROM orders
WHERE order_date >= '2026-10-25'
ORDER BY order_date, order_id;

-- @block Vežba: klasifikuj površinu prodavnice i proveri NULL pre pragova
SELECT store_id, store_name, sq_ft,
       CASE
           WHEN sq_ft IS NULL THEN 'Unknown'
           WHEN sq_ft >= 12000 THEN 'Large'
           WHEN sq_ft >= 10000 THEN 'Medium'
           ELSE 'Small'
       END AS size_band
FROM stores
ORDER BY store_id;

-- @block Uslovno brojanje: COUNT preskače NULL, a ne nulu
SELECT COUNT(*) AS all_products,
       COUNT(CASE WHEN unit_price >= 150 THEN 1 END) AS premium,
       COUNT(CASE WHEN unit_price >= 150 THEN 1 ELSE 0 END) AS incorrect_count
FROM products;
-- Očekivano: 60, 10, 60.
