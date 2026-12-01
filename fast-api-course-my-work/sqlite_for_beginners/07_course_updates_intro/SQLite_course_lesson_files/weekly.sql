-- Brightwater weekly sales report (Automate a report lesson)
-- Run:  sqlite3 brightwater.db ".read weekly.sql"
-- The sample data ends on 2026-10-31, so "the last 7 days" is measured from the latest order.
-- On a live database, replace (SELECT MAX(order_date) FROM orders) with date('now').
.bail on
.headers on
.mode csv
.output weekly_report.csv
SELECT 'Revenue, last 7 days' AS measure,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2) AS value
FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date > date((SELECT MAX(order_date) FROM orders), '-7 days');
SELECT channel, COUNT(*) AS orders
FROM orders
WHERE order_date > date((SELECT MAX(order_date) FROM orders), '-7 days')
GROUP BY channel ORDER BY orders DESC;
SELECT p.product_name, SUM(oi.quantity) AS units
FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.status <> 'Cancelled'
  AND o.order_date > date((SELECT MAX(order_date) FROM orders), '-7 days')
GROUP BY p.product_name ORDER BY units DESC LIMIT 5;
.output stdout
