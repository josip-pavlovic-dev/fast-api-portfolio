-- SQLite for Beginners - Project 1: the October store report (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- OCTOBER
-- Austin store, October 2026
SELECT order_id, order_date,
       CASE strftime('%w', order_date)
         WHEN '0' THEN 'Sun' WHEN '1' THEN 'Mon' WHEN '2' THEN 'Tue'
         WHEN '3' THEN 'Wed' WHEN '4' THEN 'Thu' WHEN '5' THEN 'Fri'
         ELSE 'Sat' END AS day,
       status,
       CASE WHEN status IN ('Cancelled', 'Returned') THEN 'CHECK' ELSE '' END AS flag
FROM orders
WHERE store_id = 1
  AND order_date BETWEEN '2026-10-01' AND '2026-10-31'
ORDER BY order_date;

-- PROBLEMS
SELECT order_id, order_date, store_id, status
FROM orders
WHERE store_id IS NOT NULL
  AND order_date BETWEEN '2026-10-01' AND '2026-10-31'
  AND status IN ('Cancelled', 'Returned')
ORDER BY store_id, order_date;

-- COUNTS
SELECT COUNT(*) AS october_orders,
       COUNT(shipped_date) AS shipped,
       MIN(order_date) AS first_order,
       MAX(order_date) AS last_order
FROM orders
WHERE store_id = 1
  AND order_date BETWEEN '2026-10-01' AND '2026-10-31';
