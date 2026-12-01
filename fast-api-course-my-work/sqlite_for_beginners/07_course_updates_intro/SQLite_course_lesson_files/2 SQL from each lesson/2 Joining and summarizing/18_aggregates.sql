-- SQLite for Beginners - Aggregate functions: COUNT, SUM, AVG, MIN, MAX (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- AGGS
SELECT COUNT(*)        AS lines,
       SUM(quantity)   AS units,
       ROUND(SUM(quantity * unit_price * (1 - discount)), 2) AS sales,
       ROUND(AVG(unit_price), 2) AS avg_price,
       MIN(unit_price) AS min_price,
       MAX(unit_price) AS max_price
FROM order_items;

-- MISTAKE AVGNULL   (deliberate mistake: this one is wrong on purpose)
SELECT AVG(sq_ft) AS avg_sq_ft,
       SUM(sq_ft) / 6.0 AS sum_div_6
FROM stores;

-- COUNT DISTINCT
SELECT COUNT(customer_id)          AS orders_with_customer,
       COUNT(DISTINCT customer_id) AS unique_customers
FROM orders;
