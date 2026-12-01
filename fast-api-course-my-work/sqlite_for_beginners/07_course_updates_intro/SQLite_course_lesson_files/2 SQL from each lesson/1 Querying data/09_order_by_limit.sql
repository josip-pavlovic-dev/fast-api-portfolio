-- SQLite for Beginners - ORDER BY, LIMIT, OFFSET and DISTINCT (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- MISTAKE LIMIT   (deliberate mistake: this one is wrong on purpose)
-- Our 5 most expensive products?
SELECT product_name, unit_price
FROM products
LIMIT 5;

-- FIX ORDER
-- Our 5 most expensive products
SELECT product_name, unit_price
FROM products
ORDER BY unit_price DESC
LIMIT 5;

-- OFFSET
-- Page 2: products 6 to 10 by price
SELECT product_name, unit_price
FROM products
ORDER BY unit_price DESC
LIMIT 5 OFFSET 5;

-- DISTINCT
SELECT DISTINCT state
FROM customers
ORDER BY state;
