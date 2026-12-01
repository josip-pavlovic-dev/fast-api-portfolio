-- Oblast 08, lekcija 09: Projekat 1 — oktobarski izveštaj prodavnice
-- Teorija: ../../../08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/09_PROJECT_1_the_october_store_report.sql

-- @block Austin (store 1), oktobar 2026: detaljan izveštaj
SELECT order_id, order_date,
       CASE strftime('%w', order_date)
           WHEN '0' THEN 'Sun'
           WHEN '1' THEN 'Mon'
           WHEN '2' THEN 'Tue'
           WHEN '3' THEN 'Wed'
           WHEN '4' THEN 'Thu'
           WHEN '5' THEN 'Fri'
           WHEN '6' THEN 'Sat'
           ELSE 'Unknown'
       END AS day,
       status,
       CASE WHEN status IN ('Cancelled', 'Returned')
            THEN 'CHECK' ELSE '' END AS flag
FROM orders
WHERE store_id = 1
  AND order_date >= '2026-10-01'
  AND order_date < '2026-11-01'
ORDER BY order_date, order_id;
-- Početna kopija: 12 redova; 2 imaju flag CHECK.

-- @block Sve prodavnice: otkazane ili vraćene porudžbine u oktobru
SELECT order_id, order_date, store_id, status
FROM orders
WHERE store_id IS NOT NULL
  AND order_date >= '2026-10-01'
  AND order_date < '2026-11-01'
  AND status IN ('Cancelled', 'Returned')
ORDER BY store_id, order_date, order_id;
-- Početna kopija: 7 ukupno, od toga 5 van Austina.
-- Za druge prodavnice isključi Austin: AND store_id <> 1.

-- @block Sažetak za Austin u oktobru
SELECT COUNT(*) AS october_orders,
       COUNT(shipped_date) AS with_shipped_date,
       MIN(order_date) AS first_order,
       MAX(order_date) AS last_order
FROM orders
WHERE store_id = 1
  AND order_date >= '2026-10-01'
  AND order_date < '2026-11-01';
-- Početna kopija: 12, 11, 2026-10-01, 2026-10-30.

-- @block Ivični slučaj: LIKE '10%' ne pogodi datume koji počinju godinom
SELECT COUNT(*) AS incorrect_date_filter
FROM orders
WHERE order_date LIKE '10%';
-- Očekivano: 0; filtriraj punu godinu i period.

-- @block Denver (store 2), septembar 2026: detaljan izveštaj
SELECT order_id, order_date,
       CASE strftime('%w', order_date)
           WHEN '0' THEN 'Sun'
           WHEN '1' THEN 'Mon'
           WHEN '2' THEN 'Tue'
           WHEN '3' THEN 'Wed'
           WHEN '4' THEN 'Thu'
           WHEN '5' THEN 'Fri'
           WHEN '6' THEN 'Sat'
           ELSE 'Unknown'
       END AS day,
       status,
       CASE WHEN status IN ('Cancelled', 'Returned')
            THEN 'CHECK' ELSE '' END AS flag
FROM orders
WHERE store_id = 2
  AND order_date >= '2026-09-01'
  AND order_date < '2026-10-01'
ORDER BY order_date, order_id;
-- Početna kopija: 19 porudžbina.

-- @block Denver: problematične porudžbine u septembru
SELECT order_id, order_date, status
FROM orders
WHERE store_id = 2
  AND order_date >= '2026-09-01'
  AND order_date < '2026-10-01'
  AND status IN ('Cancelled', 'Returned')
ORDER BY order_date, order_id;
-- Početna kopija: 0 redova.

-- @block Denver: zbirni pregled septembra
SELECT COUNT(*) AS september_orders,
       COUNT(shipped_date) AS with_shipped_date,
       MIN(order_date) AS first_order,
       MAX(order_date) AS last_order
FROM orders
WHERE store_id = 2
  AND order_date >= '2026-09-01'
  AND order_date < '2026-10-01';
-- Početna kopija: 19, 19, 2026-09-03, 2026-09-30.
