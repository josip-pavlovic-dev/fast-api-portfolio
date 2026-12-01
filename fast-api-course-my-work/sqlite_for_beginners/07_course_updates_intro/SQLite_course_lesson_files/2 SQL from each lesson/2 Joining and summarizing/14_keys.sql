-- SQLite for Beginners - Tables, keys and relationships (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- PK FK
SELECT order_id, customer_id, store_id, order_date
FROM orders
WHERE order_id = 10500;

-- LOOKUP
SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = (SELECT customer_id FROM orders WHERE order_id = 10500);
