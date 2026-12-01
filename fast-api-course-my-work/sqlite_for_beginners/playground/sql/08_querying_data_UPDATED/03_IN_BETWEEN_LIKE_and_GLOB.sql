-- Oblast 08, lekcija 03: IN, BETWEEN, LIKE i SQLite GLOB
-- Teorija: ../../../08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/03_IN_BETWEEN_LIKE_and_GLOB.sql

-- @block IN: kupci iz tri države
SELECT customer_id, first_name, last_name, state
FROM customers
WHERE state IN ('TX', 'CO', 'GA')
ORDER BY customer_id;
-- Početna kopija: 225 kupaca.

-- @block Poređenje sa istim uslovima pomoću OR
SELECT customer_id, first_name, last_name, state
FROM customers
WHERE state = 'TX' OR state = 'CO' OR state = 'GA'
ORDER BY customer_id;

-- @block NOT IN: NULL stanje se ne bira
SELECT customer_id, state
FROM customers
WHERE state NOT IN ('TX', 'CO', 'GA')
ORDER BY customer_id;

-- @block BETWEEN uključuje obe granice
SELECT order_id, order_date
FROM orders
WHERE order_date BETWEEN '2026-01-01' AND '2026-01-31'
ORDER BY order_date, order_id;
-- Početna kopija: 148 porudžbina.

-- @block BETWEEN i NULL logika
SELECT
    5 BETWEEN 10 AND NULL AS false_and_unknown,
    5 BETWEEN 1 AND NULL AS true_and_unknown,
    NULL BETWEEN 1 AND 10 AS null_value;
-- Rezultat: 0, NULL, NULL. TRUE AND UNKNOWN je UNKNOWN; FALSE AND UNKNOWN je FALSE.

-- @block LIKE: procenat znači nula ili više znakova
SELECT product_id, product_name
FROM products
WHERE product_name LIKE '%pan%'
ORDER BY product_id;
-- Početna kopija: 5 proizvoda.

-- @block GLOB razlikuje velika i mala slova
SELECT product_id, product_name
FROM products
WHERE product_name GLOB '*pan*'
ORDER BY product_id;
-- Početna kopija: 3 proizvoda.

-- @block GLOB skup znakova P ili p
SELECT product_id, product_name
FROM products
WHERE product_name GLOB '*[Pp]an*'
ORDER BY product_id;
-- Početna kopija: 5 proizvoda.

-- @block Doslovni džokeri u LIKE obrascu uz ESCAPE
SELECT
    'popust 100%' LIKE '%!%%' ESCAPE '!' AS literal_percent,
    'item_1' LIKE 'item!_1' ESCAPE '!' AS literal_underscore;
-- Očekivano: 1, 1.

-- @block Vežba: SKU koji počinje sa BW-07
SELECT sku, product_name
FROM products
WHERE sku LIKE 'BW-07%'
ORDER BY sku;
-- Početna kopija: 7 proizvoda.

-- @block Vežba: porudžbine od 1. do 7. marta, uključujući oba datuma
SELECT order_id, order_date
FROM orders
WHERE order_date BETWEEN '2026-03-01' AND '2026-03-07'
ORDER BY order_date, order_id;
-- Početna kopija: 34 porudžbine.
