-- SQLite for Beginners - UNION, INTERSECT and EXCEPT (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- UNION
SELECT city, state FROM stores
UNION
SELECT city, state FROM customers
ORDER BY state, city
LIMIT 15;

-- INTERSECT
-- Cities with a store AND customers
SELECT city FROM stores
INTERSECT
SELECT city FROM customers;

-- EXCEPT
-- Products never sold
SELECT product_id FROM products
EXCEPT
SELECT product_id FROM order_items;

-- MISTAKE COLS   (deliberate mistake: this one is wrong on purpose)
SELECT city, state FROM stores
UNION
SELECT city FROM customers;
