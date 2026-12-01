-- SQLite for Beginners - Capstone part 2: hand over a healthy database (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
-- Setup used in the video: .mode table
VACUUM INTO 'brightwater_before_loyalty.db';
.shell dir /b *.db
PRAGMA integrity_check;
PRAGMA foreign_keys = ON;
PRAGMA foreign_key_check;
EXPLAIN QUERY PLAN
SELECT o.customer_id, SUM(oi.quantity * oi.unit_price * (1 - oi.discount))
FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.customer_id IS NOT NULL AND o.status <> 'Cancelled'
  AND o.order_date >= '2025-10-31'
GROUP BY o.customer_id;
CREATE INDEX idx_orders_cust_date ON orders(customer_id, order_date);
EXPLAIN QUERY PLAN
SELECT o.customer_id, SUM(oi.quantity * oi.unit_price * (1 - oi.discount))
FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.customer_id IS NOT NULL AND o.status <> 'Cancelled'
  AND o.order_date >= '2025-10-31'
GROUP BY o.customer_id;
ANALYZE;
.quit
-- C:\> sqlite3 brightwater.db ".read migration_001.sql"
-- C:\> sqlite3 brightwater.db
.mode table
SELECT new_tier, COUNT(*) FROM customers GROUP BY new_tier;
.quit
-- C:\> sqlite3 brightwater.db ".read migration_001.sql"
-- C:\> sqlite3 brightwater.db "VACUUM INTO 'brightwater_2026_11_11.db'"
-- C:\> sqlite3 restore_check.db
.mode table
.restore brightwater_2026_11_11.db
PRAGMA integrity_check;
SELECT (SELECT COUNT(*) FROM customers) AS customers,
       (SELECT COUNT(*) FROM orders) AS orders,
       (SELECT COUNT(*) FROM order_items) AS order_items;
.open brightwater.db
PRAGMA journal_mode = WAL;
