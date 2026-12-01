-- SQLite for Beginners - INNER JOIN (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- JOIN
SELECT o.order_id, o.order_date,
       c.first_name, c.last_name
FROM orders AS o
INNER JOIN customers AS c
        ON c.customer_id = o.customer_id
LIMIT 10;

-- THREE
SELECT o.order_id, p.product_name, oi.quantity, oi.unit_price
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p     ON p.product_id = oi.product_id
WHERE o.order_id = 10500;

-- MISTAKE AMBIG   (deliberate mistake: this one is wrong on purpose)
SELECT order_id, product_name, quantity, unit_price
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id;

-- FIX PREFIX
SELECT oi.order_id, p.product_name, oi.quantity, oi.unit_price
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
LIMIT 10;
