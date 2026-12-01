-- SQLite for Beginners - CASE: if-then logic in a query (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- CASE
SELECT product_name, unit_price,
       CASE
         WHEN unit_price >= 150 THEN 'Premium'
         WHEN unit_price >= 50  THEN 'Mid-range'
         ELSE 'Budget'
       END AS price_band
FROM products
ORDER BY unit_price DESC;

-- MISTAKE ORDER   (deliberate mistake: this one is wrong on purpose)
SELECT product_name, unit_price,
       CASE
         WHEN unit_price >= 50  THEN 'Mid-range'
         WHEN unit_price >= 150 THEN 'Premium'
         ELSE 'Budget'
       END AS price_band
FROM products
ORDER BY unit_price DESC;

-- CASE SIMPLE
SELECT order_id, status,
       CASE status
         WHEN 'Delivered' THEN 'Done'
         WHEN 'Cancelled' THEN 'Problem'
         WHEN 'Returned'  THEN 'Problem'
         ELSE 'In progress'
       END AS stage
FROM orders
WHERE order_date >= '2026-10-25';
