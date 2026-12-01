-- SQLite for Beginners - Dates and times in SQLite (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- DATE FUNCS
SELECT date('now')                  AS today,
       date('now', '-30 days')      AS thirty_days_ago,
       date('now', 'start of month') AS month_start,
       strftime('%Y', 'now')        AS this_year;

-- STRFTIME
SELECT order_id, order_date,
       strftime('%Y-%m', order_date) AS year_month,
       strftime('%w', order_date)    AS weekday_num
FROM orders
LIMIT 10;

-- DAYS TO SHIP
SELECT order_id, order_date, shipped_date,
       julianday(shipped_date) - julianday(order_date) AS days_to_ship
FROM orders
WHERE channel = 'Online' AND shipped_date IS NOT NULL
LIMIT 10;

-- MISTAKE MONTH   (deliberate mistake: this one is wrong on purpose)
-- Orders in March 2026?
SELECT COUNT(*) FROM orders
WHERE order_date LIKE '%-3-%';

-- FIX MONTH
SELECT COUNT(*) FROM orders
WHERE strftime('%Y-%m', order_date) = '2026-03';
