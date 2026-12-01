-- SQLite for Beginners - Filtering with WHERE: AND, OR and brackets (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- WHERE
SELECT order_id, channel, order_date, status
FROM orders
WHERE status = 'Returned';

-- AND
SELECT order_id, channel, order_date, status
FROM orders
WHERE status = 'Returned'
  AND channel = 'Online';

-- MISTAKE NOPAREN   (deliberate mistake: this one is wrong on purpose)
-- Returned or Cancelled orders from store 1
SELECT order_id, store_id, status
FROM orders
WHERE status = 'Returned' OR status = 'Cancelled'
  AND store_id = 1;

-- FIX PAREN
-- Returned or Cancelled orders from store 1
SELECT order_id, store_id, status
FROM orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1;
