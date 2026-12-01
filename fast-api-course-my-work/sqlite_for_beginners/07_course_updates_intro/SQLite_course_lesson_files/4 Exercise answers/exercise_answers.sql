-- SQLite for Beginners - answers to every "Your turn" exercise
-- Try each exercise yourself first. There's often more than one correct answer:
-- if your query returns the same rows, it's right.
-- Run the queries in DB Browser (Execute SQL tab) or in sqlite3 on brightwater.db.
-- Exercises that change data (the Building and changing data lessons onward) are best done on a copy:
--     sqlite3 brightwater.db "VACUUM INTO 'brightwater_practice.db'"

------------------------------------------------------------------------------
-- Set up
------------------------------------------------------------------------------
-- In DB Browser: File > Open Database > brightwater.db, then in Execute SQL:
SELECT * FROM stores;
-- In the terminal:   sqlite3 brightwater.db   then type the same query.

------------------------------------------------------------------------------
-- Tour of the dataset
------------------------------------------------------------------------------
-- .schema customers
-- .mode table
SELECT * FROM suppliers;
-- Countries: run this to see them once each
SELECT DISTINCT country FROM suppliers;

------------------------------------------------------------------------------
-- SELECT
------------------------------------------------------------------------------
SELECT product_name, unit_price,
       ROUND(unit_price * 1.08, 2) AS price_with_tax
FROM products;

------------------------------------------------------------------------------
-- WHERE, AND, OR and brackets
------------------------------------------------------------------------------
SELECT order_id, channel, status
FROM orders
WHERE channel = 'Phone'
  AND (status = 'Cancelled' OR status = 'Returned');
-- Without the brackets, Cancelled orders from every channel would appear.

------------------------------------------------------------------------------
-- IN, BETWEEN, LIKE and GLOB
------------------------------------------------------------------------------
SELECT sku, product_name FROM products WHERE sku LIKE 'BW-07%';
SELECT order_id, order_date FROM orders
WHERE order_date BETWEEN '2026-03-01' AND '2026-03-07';

------------------------------------------------------------------------------
-- NULL
------------------------------------------------------------------------------
SELECT store_name FROM stores WHERE sq_ft IS NULL;
SELECT store_name, IFNULL(sq_ft, 0) AS sq_ft FROM stores;

------------------------------------------------------------------------------
-- ORDER BY, LIMIT, DISTINCT
------------------------------------------------------------------------------
SELECT product_name, unit_price FROM products ORDER BY unit_price ASC LIMIT 10;
SELECT DISTINCT status FROM orders;

------------------------------------------------------------------------------
-- CASE
------------------------------------------------------------------------------
SELECT store_name, sq_ft,
       CASE WHEN sq_ft IS NULL   THEN 'Unknown'
            WHEN sq_ft >= 12000  THEN 'Large'
            WHEN sq_ft >= 10000  THEN 'Medium'
            ELSE 'Small' END AS size_band
FROM stores;

------------------------------------------------------------------------------
-- Text and number functions
------------------------------------------------------------------------------
SELECT UPPER(product_name) || ' (' || sku || ')' AS label FROM products;
SELECT product_name, ROUND(unit_price) AS price_rounded FROM products;

------------------------------------------------------------------------------
-- Dates and times
------------------------------------------------------------------------------
SELECT ROUND(AVG(julianday(shipped_date) - julianday(order_date)), 1) AS avg_days_to_ship
FROM orders
WHERE channel = 'Online' AND shipped_date IS NOT NULL;

SELECT COUNT(*) AS saturday_orders
FROM orders
WHERE strftime('%w', order_date) = '6';

------------------------------------------------------------------------------
-- Project 1 - the Denver report (store 2, September 2026)
------------------------------------------------------------------------------
SELECT order_id, order_date,
       CASE strftime('%w', order_date)
         WHEN '0' THEN 'Sun' WHEN '1' THEN 'Mon' WHEN '2' THEN 'Tue'
         WHEN '3' THEN 'Wed' WHEN '4' THEN 'Thu' WHEN '5' THEN 'Fri'
         ELSE 'Sat' END AS day,
       status,
       CASE WHEN status IN ('Cancelled', 'Returned') THEN 'CHECK' ELSE '' END AS flag
FROM orders
WHERE store_id = 2
  AND order_date BETWEEN '2026-09-01' AND '2026-09-30'
ORDER BY order_date;

SELECT order_id, order_date, status
FROM orders
WHERE store_id = 2
  AND order_date BETWEEN '2026-09-01' AND '2026-09-30'
  AND status IN ('Cancelled', 'Returned')
ORDER BY order_date;

SELECT COUNT(*) AS september_orders,
       COUNT(shipped_date) AS shipped,
       MIN(order_date) AS first_order,
       MAX(order_date) AS last_order
FROM orders
WHERE store_id = 2
  AND order_date BETWEEN '2026-09-01' AND '2026-09-30';
-- Save the three queries in a text file called project1.sql.

------------------------------------------------------------------------------
-- Tables, keys and relationships
------------------------------------------------------------------------------
SELECT store_id FROM orders WHERE order_id = 10777;
SELECT store_name, city FROM stores
WHERE store_id = (SELECT store_id FROM orders WHERE order_id = 10777);

------------------------------------------------------------------------------
-- INNER JOIN
------------------------------------------------------------------------------
SELECT c.category_name, p.product_name
FROM products p
JOIN categories c ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name;

------------------------------------------------------------------------------
-- LEFT, RIGHT and FULL OUTER JOIN
------------------------------------------------------------------------------
SELECT s.store_name, e.first_name, e.last_name
FROM stores s
LEFT JOIN employees e ON e.store_id = s.store_id
ORDER BY s.store_name;

SELECT s.store_name
FROM stores s
LEFT JOIN employees e ON e.store_id = s.store_id
WHERE e.employee_id IS NULL;
-- No rows: every Brightwater store has at least one employee.

------------------------------------------------------------------------------
-- Self joins
------------------------------------------------------------------------------
SELECT c.category_name, parent.category_name AS parent_category
FROM categories c
LEFT JOIN categories parent ON parent.category_id = c.parent_id
ORDER BY parent_category, c.category_name;

------------------------------------------------------------------------------
-- Aggregate functions
------------------------------------------------------------------------------
SELECT SUM(quantity) AS units_sold,
       ROUND(AVG(discount), 3) AS avg_discount
FROM order_items
WHERE product_id = 7;

------------------------------------------------------------------------------
-- GROUP BY and HAVING
------------------------------------------------------------------------------
SELECT status, COUNT(*) AS orders FROM orders GROUP BY status ORDER BY orders DESC;
SELECT status, COUNT(*) AS orders FROM orders GROUP BY status HAVING COUNT(*) > 100;

------------------------------------------------------------------------------
-- Subqueries
------------------------------------------------------------------------------
SELECT p.product_name
FROM products p
WHERE NOT EXISTS (SELECT 1 FROM order_items oi WHERE oi.product_id = p.product_id);

SELECT p.category_id, p.product_name, p.unit_price
FROM products p
JOIN (SELECT category_id, MAX(unit_price) AS top_price
      FROM products GROUP BY category_id) m
  ON m.category_id = p.category_id AND m.top_price = p.unit_price
ORDER BY p.category_id;

------------------------------------------------------------------------------
-- CTEs
------------------------------------------------------------------------------
WITH per_customer AS (
  SELECT customer_id, COUNT(*) AS orders
  FROM orders
  WHERE customer_id IS NOT NULL
  GROUP BY customer_id
)
SELECT * FROM per_customer WHERE orders >= 12 ORDER BY orders DESC;

WITH RECURSIVE tree(category_id, path, depth) AS (
  SELECT category_id, category_name, 0
  FROM categories WHERE parent_id IS NULL
  UNION ALL
  SELECT c.category_id, t.path || ' > ' || c.category_name, t.depth + 1
  FROM categories c JOIN tree t ON c.parent_id = t.category_id
)
SELECT path FROM tree WHERE depth = 2 ORDER BY path;
-- Two rows, such as Kitchen > Cookware > Frying Pans.

------------------------------------------------------------------------------
-- UNION, INTERSECT, EXCEPT
------------------------------------------------------------------------------
SELECT first_name, last_name, 'Employee' AS person_type FROM employees
UNION ALL
SELECT first_name, last_name, 'Customer' FROM customers
ORDER BY last_name, first_name;

------------------------------------------------------------------------------
-- Project 2 - revenue by store and year
------------------------------------------------------------------------------
WITH sales AS (
  SELECT o.store_id, strftime('%Y', o.order_date) AS year,
         SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.store_id IS NOT NULL AND o.status <> 'Cancelled'
  GROUP BY o.store_id, year
)
SELECT s.store_name, sales.year, ROUND(sales.revenue, 2) AS revenue
FROM sales JOIN stores s ON s.store_id = sales.store_id
ORDER BY s.store_name, sales.year;
-- The note to Daniel: see project2_brief.txt for an example.

------------------------------------------------------------------------------
-- Data types and STRICT tables
------------------------------------------------------------------------------
CREATE TEMP TABLE price_test (price REAL) STRICT;
INSERT INTO price_test VALUES (9.99);     -- works
INSERT INTO price_test VALUES (10);       -- works: the integer 10 is stored as 10.0
INSERT INTO price_test VALUES ('ten');    -- fails: cannot store TEXT value in REAL column
SELECT * FROM price_test;
DROP TABLE price_test;

------------------------------------------------------------------------------
-- CREATE TABLE with keys and constraints
------------------------------------------------------------------------------
PRAGMA foreign_keys = ON;
CREATE TABLE store_events (
  event_id   INTEGER PRIMARY KEY,
  store_id   INTEGER NOT NULL REFERENCES stores(store_id),
  event_name TEXT NOT NULL,
  event_date TEXT
);
INSERT INTO store_events (store_id, event_name, event_date) VALUES (1, 'Summer sale', '2026-07-04');   -- works
INSERT INTO store_events (store_id, event_name, event_date) VALUES (99, 'Grand opening', '2026-12-01'); -- FOREIGN KEY constraint failed
SELECT * FROM store_events;

------------------------------------------------------------------------------
-- INSERT with RETURNING
-- (gift_cards as built in the CREATE TABLE and INSERT lessons, with the column still called "code")
------------------------------------------------------------------------------
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (200, 'BW-GC-0005', 20),
       (201, 'BW-GC-0006', 40)
RETURNING card_id, code;

------------------------------------------------------------------------------
-- UPSERT
------------------------------------------------------------------------------
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', 40)
ON CONFLICT (code) DO UPDATE SET balance = excluded.balance
RETURNING code, balance;

------------------------------------------------------------------------------
-- ALTER TABLE and generated columns
------------------------------------------------------------------------------
ALTER TABLE gift_cards ADD COLUMN expires_on TEXT;
CREATE TABLE price_test2 (
  product_id     INTEGER PRIMARY KEY,
  unit_price     REAL,
  price_with_tax REAL GENERATED ALWAYS AS (ROUND(unit_price * 1.08, 2)) STORED
);
INSERT INTO price_test2 (product_id, unit_price) SELECT product_id, unit_price FROM products LIMIT 5;
SELECT * FROM price_test2;
DROP TABLE price_test2;

------------------------------------------------------------------------------
-- Transactions
------------------------------------------------------------------------------
BEGIN;
DELETE FROM gift_cards;
SELECT COUNT(*) FROM gift_cards;   -- 0
ROLLBACK;
SELECT COUNT(*) FROM gift_cards;   -- all back

------------------------------------------------------------------------------
-- Views
------------------------------------------------------------------------------
CREATE VIEW v_customer_orders AS
SELECT c.customer_id, c.first_name, c.last_name, COUNT(o.order_id) AS orders
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id;

SELECT * FROM v_customer_orders WHERE orders >= 10 ORDER BY orders DESC;

------------------------------------------------------------------------------
-- Window functions 1
------------------------------------------------------------------------------
WITH ranked AS (
  SELECT customer_id, order_id, order_date,
         ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date DESC, order_id DESC) AS rn
  FROM orders
  WHERE customer_id IS NOT NULL
)
SELECT * FROM ranked WHERE rn <= 3 ORDER BY customer_id, rn;

------------------------------------------------------------------------------
-- Window functions 2
------------------------------------------------------------------------------
WITH m AS (
  SELECT store_id, strftime('%Y-%m', order_date) AS month, COUNT(*) AS orders
  FROM orders
  WHERE store_id IS NOT NULL
  GROUP BY store_id, month
)
SELECT store_id, month, orders,
       SUM(orders) OVER (PARTITION BY store_id ORDER BY month) AS running_orders
FROM m
ORDER BY store_id, month;

------------------------------------------------------------------------------
-- JSON
------------------------------------------------------------------------------
SELECT product_name FROM products WHERE attributes ->> '$.material' = 'copper';

SELECT j.value AS material, COUNT(*) AS products
FROM products p, json_each(p.attributes) AS j
WHERE j.key = 'material'
GROUP BY j.value
ORDER BY products DESC;

------------------------------------------------------------------------------
-- Full-text search (after building product_search in the video)
------------------------------------------------------------------------------
SELECT product_name FROM product_search WHERE product_search MATCH 'set' ORDER BY rank;
SELECT product_name FROM product_search WHERE product_search MATCH '"Dinner Set"' ORDER BY rank;
-- set finds every name containing the word "set"; "Dinner Set" only finds names
-- where the two words appear next to each other, in that order.

------------------------------------------------------------------------------
-- Indexes
------------------------------------------------------------------------------
EXPLAIN QUERY PLAN
SELECT * FROM orders WHERE order_date BETWEEN '2026-10-01' AND '2026-10-31';   -- SCAN orders
CREATE INDEX idx_orders_date ON orders(order_date);
EXPLAIN QUERY PLAN
SELECT * FROM orders WHERE order_date BETWEEN '2026-10-01' AND '2026-10-31';   -- SEARCH orders USING INDEX
DROP INDEX idx_orders_date;   -- optional: put the database back as it was

------------------------------------------------------------------------------
-- Import and export (sqlite3)
------------------------------------------------------------------------------
-- .headers on
-- .mode csv
-- .once products.csv
-- SELECT * FROM products;
-- In DB Browser: File > Import > Table from CSV file > new_products.csv,
--   table name new_products2, tick "Column names in first line".

------------------------------------------------------------------------------
-- stock_check.sql  (see stock_check.sql in the lesson files)
------------------------------------------------------------------------------
-- Run from the terminal:   sqlite3 brightwater.db ".read stock_check.sql"

------------------------------------------------------------------------------
-- Back up and restore (sqlite3, from the terminal)
------------------------------------------------------------------------------
-- sqlite3 brightwater.db "VACUUM INTO 'brightwater_2026_11_11.db'"
-- sqlite3 restore_test.db
--   .restore brightwater_2026_11_11.db
--   PRAGMA integrity_check;
--   SELECT COUNT(*) FROM customers;    -- 500, the same as the live database

------------------------------------------------------------------------------
-- Health checks
------------------------------------------------------------------------------
PRAGMA quick_check;
PRAGMA integrity_check;
-- On brightwater_load_test.db:
--   PRAGMA foreign_key_check;
--   DELETE FROM order_items WHERE rowid IN (6827, 6828, 6829);
--   (or: DELETE FROM order_items WHERE product_id NOT IN (SELECT product_id FROM products);)
--   PRAGMA foreign_key_check;   -- now returns nothing

------------------------------------------------------------------------------
-- VACUUM and PRAGMA optimize (on a practice copy)
------------------------------------------------------------------------------
-- PRAGMA freelist_count;
-- DELETE FROM order_items WHERE order_id IN (SELECT order_id FROM orders WHERE status = 'Cancelled');
-- DELETE FROM orders WHERE status = 'Cancelled';
-- PRAGMA freelist_count;     -- more than 0
-- VACUUM;
-- PRAGMA freelist_count;     -- 0
-- PRAGMA optimize;

------------------------------------------------------------------------------
-- Migration 2  (see migration_002_answer.sql in the lesson files)
------------------------------------------------------------------------------

------------------------------------------------------------------------------
-- WAL and read-only (on a practice copy)
------------------------------------------------------------------------------
-- sqlite3 brightwater_practice.db
--   PRAGMA journal_mode = WAL;      -- answers: wal
--   SELECT COUNT(*) FROM orders;    -- while it's open, the -wal and -shm files appear in the folder
--   .quit
-- sqlite3 -readonly brightwater_practice.db
--   SELECT COUNT(*) FROM customers;                                   -- works
--   UPDATE customers SET loyalty_tier = 'Gold' WHERE customer_id = 1; -- attempt to write a readonly database

------------------------------------------------------------------------------
-- Archive revenue and sqldiff
------------------------------------------------------------------------------
-- ATTACH DATABASE 'archive.db' AS archive;
-- SELECT ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2) AS archive_revenue
-- FROM archive.orders o JOIN archive.order_items oi ON oi.order_id = o.order_id
-- WHERE o.status <> 'Cancelled';
-- DETACH DATABASE archive;
-- From the terminal:
--   sqlite3 brightwater.db "VACUUM INTO 'brightwater_copy.db'"
--   sqlite3 brightwater_copy.db "UPDATE products SET unit_price = 89.99 WHERE product_id = 7"
--   sqldiff brightwater.db brightwater_copy.db

------------------------------------------------------------------------------
-- Data cleaning (on customers_staging)
------------------------------------------------------------------------------
-- SELECT * FROM customers_staging WHERE email NOT LIKE '%@%';
-- UPDATE customers_staging SET state = UPPER(TRIM(state));
-- SELECT DISTINCT state FROM customers_staging;

------------------------------------------------------------------------------
-- Capstone part 1 - Gold threshold of 3,500
------------------------------------------------------------------------------
WITH c AS (
  SELECT o.customer_id,
         SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.customer_id IS NOT NULL AND o.status <> 'Cancelled'
    AND o.order_date >= date('2026-10-31', '-12 months')
  GROUP BY o.customer_id
)
SELECT CASE WHEN spend >= 3500 THEN 'Gold'
            WHEN spend >= 1500 THEN 'Silver'
            ELSE 'Bronze' END AS new_tier,
       COUNT(*) AS customers,
       ROUND(AVG(spend), 2) AS avg_spend
FROM c
GROUP BY new_tier
ORDER BY avg_spend DESC;

------------------------------------------------------------------------------
-- Capstone part 2 - sqldiff summary
------------------------------------------------------------------------------
-- sqldiff --summary brightwater_before_loyalty.db brightwater.db
-- customers is reported as changed: its design now includes new_tier, so sqldiff may
-- report it as an incompatible schema. sqlite_stat1 is new (from ANALYZE).
-- Every other table shows 0 changes. Indexes hold no table rows, so they aren't listed.
