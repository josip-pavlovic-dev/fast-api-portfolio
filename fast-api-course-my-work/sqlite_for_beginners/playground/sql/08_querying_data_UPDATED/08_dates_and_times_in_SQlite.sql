-- Oblast 08, lekcija 08: datumi i vreme u SQLite-u
-- Teorija: ../../../08_querying_data_UPDATED/08_dates_and_times_in_SQlite.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/08_dates_and_times_in_SQlite.sql

-- @block Trenutni datum i modifikatori (rezultat zavisi od trenutka izvršavanja)
SELECT date('now') AS today,
       date('now', '-30 days') AS thirty_days_ago,
       date('now', 'start of month') AS month_start,
       strftime('%Y', 'now') AS this_year;

-- @block Ponovljiv primer sa fiksnim datumom
SELECT date('2026-11-10') AS fixed_date,
       date('2026-11-10', '-30 days') AS thirty_days_before,
       date('2026-11-10', 'start of month') AS month_start;

-- @block strftime: godina-mesec i dan u sedmici
SELECT order_id, order_date,
       strftime('%Y-%m', order_date) AS year_month,
       strftime('%w', order_date) AS weekday_num
FROM orders
ORDER BY order_date, order_id
LIMIT 10;
-- %w vraća tekst: 0 nedelja, 6 subota.

-- @block Razlika datuma u danima
SELECT order_id, order_date, shipped_date,
       julianday(shipped_date) - julianday(order_date) AS days_to_ship
FROM orders
WHERE channel = 'Online'
  AND shipped_date IS NOT NULL
ORDER BY order_id
LIMIT 10;

-- @block Namerno pogrešan filter: ne odgovara dvocifrenom mesecu i godini
SELECT COUNT(*) AS incorrect_march_count
FROM orders
WHERE order_date LIKE '%-3-%';
-- Očekivano: 0.

-- @block March 2026 pomoću strftime
SELECT COUNT(*) AS march_orders
FROM orders
WHERE strftime('%Y-%m', order_date) = '2026-03';
-- Početna kopija: 150.

-- @block Isti mesec kao BETWEEN za YYYY-MM-DD datume
SELECT COUNT(*) AS march_orders
FROM orders
WHERE order_date BETWEEN '2026-03-01' AND '2026-03-31';

-- @block Poluotvoren opseg: koristan i za dosledne timestampove
SELECT COUNT(*) AS march_orders
FROM orders
WHERE order_date >= '2026-03-01'
  AND order_date < '2026-04-01';

-- @block Prosečno vreme slanja online porudžbina
SELECT COUNT(*) AS orders_with_ship_date,
       COUNT(julianday(shipped_date) - julianday(order_date)) AS calculated_intervals,
       ROUND(AVG(julianday(shipped_date) - julianday(order_date)), 1) AS avg_days_to_ship
FROM orders
WHERE channel = 'Online'
  AND shipped_date IS NOT NULL;
-- Početna kopija: 1264, 1264, 2.7.

-- @block Broj subotnjih porudžbina
SELECT COUNT(*) AS saturday_orders
FROM orders
WHERE strftime('%w', order_date) = '6';
-- Početna kopija: 496, svi kanali i svi datumi.

-- @block Pregled plana bez kreiranja ili izmene indeksa
EXPLAIN QUERY PLAN
SELECT COUNT(*)
FROM orders
WHERE order_date >= '2026-03-01'
  AND order_date < '2026-04-01';
