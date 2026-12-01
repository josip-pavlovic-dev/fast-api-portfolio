-- Oblast 08, lekcija 02: WHERE, AND, OR i zagrade
-- Teorija: ../../../08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/02_filtering_with_WHERE_AND_OR_and_brackets.sql

-- @block Jednostavan uslov
SELECT order_id, channel, order_date, status
FROM orders
WHERE status = 'Returned'
ORDER BY order_id
LIMIT 20;

-- @block Uslovi povezani sa AND
SELECT order_id, channel, order_date, status
FROM orders
WHERE status = 'Returned'
  AND channel = 'Online'
ORDER BY order_id;

-- @block OR uz obaveznu grupu uslova
SELECT order_id, channel, status
FROM orders
WHERE channel = 'Phone'
  AND (status = 'Cancelled' OR status = 'Returned')
ORDER BY order_id;
-- U početnoj kopiji: 18 redova.

-- @block Isti statusi uz IN
SELECT order_id, channel, status
FROM orders
WHERE channel = 'Phone'
  AND status IN ('Cancelled', 'Returned')
ORDER BY order_id;

-- @block Primer prioriteta operatora: ova varijanta namerno nema zagrade
SELECT order_id, store_id, status
FROM orders
WHERE status = 'Returned'
   OR status = 'Cancelled' AND store_id = 1
ORDER BY order_id;
-- AND se grupiše pre OR, pa vraćeni redovi iz bilo koje prodavnice prolaze.

-- @block Ista namera, sa zagradama
SELECT order_id, store_id, status
FROM orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1
ORDER BY order_id;

-- @block NULL nije jednak ni različit od obične vrednosti
SELECT order_id, store_id
FROM orders
WHERE store_id <> 1 OR store_id IS NULL
ORDER BY order_id
LIMIT 10;
