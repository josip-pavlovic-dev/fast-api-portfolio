-- Oblast 08, lekcija 05: ORDER BY, LIMIT, OFFSET i DISTINCT
-- Teorija: ../../../08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/05_ORDER_BY_LIMIT_OFFSET_and_DISTINCT.sql

-- @block Namerno nedovoljno: LIMIT sam po sebi ne bira najskuplje proizvode
SELECT product_id, product_name, unit_price
FROM products
LIMIT 5;

-- @block Pet najskupljih, sa stabilnim redosledom za jednake cene
SELECT product_id, product_name, unit_price
FROM products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
-- U početnoj kopiji najviša cena je 899.0.

-- @block Sledećih pet po istom redosledu
SELECT product_id, product_name, unit_price
FROM products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5 OFFSET 5;

-- @block Deset najjeftinijih proizvoda
SELECT product_id, product_name, unit_price
FROM products
ORDER BY unit_price ASC, product_id ASC
LIMIT 10;

-- @block DISTINCT stanja kupaca
SELECT DISTINCT state
FROM customers
ORDER BY state;
-- Početna kopija: 10 država.

-- @block DISTINCT statusa porudžbina
SELECT DISTINCT status
FROM orders
ORDER BY status;
-- Početna kopija: 5 statusa.

-- @block Više kolona: jedinstveni par države i grada
SELECT DISTINCT state, city
FROM customers
ORDER BY state, city;

-- @block COUNT(DISTINCT) ne broji NULL; COUNT(*) broji sve kupce
SELECT COUNT(DISTINCT city) AS known_distinct_cities,
       COUNT(*) AS all_customers,
       COUNT(city) AS customers_with_city
FROM customers;

-- @block NULL eksplicitno na kraju sortiranja (SQLite 3.30.0+)
SELECT customer_id, state, city
FROM customers
ORDER BY city ASC NULLS LAST, customer_id ASC
LIMIT 10;
