-- SQLite for Beginners - Subqueries (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- SCALAR
SELECT product_name, unit_price
FROM products
WHERE unit_price > (SELECT AVG(unit_price) FROM products)
ORDER BY unit_price DESC;

-- IN
SELECT first_name, last_name, loyalty_tier
FROM customers
WHERE customer_id IN (SELECT customer_id FROM orders
                      WHERE status = 'Returned')
LIMIT 10;

-- MISTAKE NOTIN   (deliberate mistake: this one is wrong on purpose)
-- Customers who never ordered?
SELECT COUNT(*) FROM customers
WHERE customer_id NOT IN (SELECT customer_id FROM orders);

-- FIX NOTEXISTS
SELECT customer_id, first_name, last_name FROM customers c
WHERE NOT EXISTS (SELECT 1 FROM orders o
                  WHERE o.customer_id = c.customer_id);
