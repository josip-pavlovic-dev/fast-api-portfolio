-- SQLite for Beginners - IN, BETWEEN, LIKE and GLOB (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- IN
SELECT customer_id, first_name, last_name, state
FROM customers
WHERE state IN ('TX', 'CO', 'GA');

-- BETWEEN
SELECT order_id, order_date, status
FROM orders
WHERE order_date BETWEEN '2026-01-01' AND '2026-01-31';

-- LIKE
SELECT product_name, unit_price
FROM products
WHERE product_name LIKE '%pan%';

-- MISTAKE GLOB   (deliberate mistake: this one is wrong on purpose)
SELECT product_name, unit_price
FROM products
WHERE product_name GLOB '*pan*';

-- FIX GLOB
SELECT product_name, unit_price
FROM products
WHERE product_name GLOB '*[Pp]an*';
