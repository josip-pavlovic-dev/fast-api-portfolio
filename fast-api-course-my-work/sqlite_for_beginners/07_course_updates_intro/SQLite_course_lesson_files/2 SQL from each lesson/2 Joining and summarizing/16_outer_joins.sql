-- SQLite for Beginners - LEFT, RIGHT and FULL OUTER JOIN (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- LEFT
-- Products that have never sold
SELECT p.product_id, p.product_name, oi.order_id
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.product_id
WHERE oi.order_id IS NULL;

-- MISTAKE WHERE   (deliberate mistake: this one is wrong on purpose)
-- Every customer, with any October 2026 orders
SELECT c.customer_id, c.first_name, o.order_id, o.order_date
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_date LIKE '2026-10%';

-- FIX ON
-- Every customer, with any October 2026 orders
SELECT c.customer_id, c.first_name, o.order_id, o.order_date
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
                  AND o.order_date LIKE '2026-10%';

-- FULL
SELECT p.product_name, s.supplier_name
FROM products p
FULL OUTER JOIN suppliers s ON s.supplier_id = p.supplier_id
WHERE p.product_id IS NULL OR s.supplier_id IS NULL;
