-- Oblast 12, lekcija 09: Work across multiple databases
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.md
-- CLI:
-- ../../../playground/cli/20_work_across_multiple_databases.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.py
--
-- Pokreni nad read-only Brightwater main bazom:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/09_work_across_multiple_databases.sql
--
-- Archive attach je read-only samo ako se koristi mode=ro URI forma.

.bail on
.headers on
.mode column

-- @block 1: Attach archive read-only
ATTACH DATABASE 'file:fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/archive.db?mode=ro'
AS archive;

.databases

-- @block 2: Main i archive counts
SELECT COUNT(*) AS main_orders
FROM main.orders;

SELECT COUNT(*) AS archive_orders
FROM archive.orders;

-- @block 3: UNION ALL
SELECT COUNT(*) AS combined_orders
FROM (
    SELECT order_id FROM main.orders
    UNION ALL
    SELECT order_id FROM archive.orders
) AS combined;

-- @block 4: UNION i INTERSECT
SELECT COUNT(*) AS unique_order_ids
FROM (
    SELECT order_id FROM main.orders
    UNION
    SELECT order_id FROM archive.orders
) AS unique_ids;

SELECT COUNT(*) AS overlap_order_ids
FROM (
    SELECT order_id FROM main.orders
    INTERSECT
    SELECT order_id FROM archive.orders
) AS overlap_ids;

-- @block 5: EXCEPT
SELECT COUNT(*) AS main_only_ids
FROM (
    SELECT order_id FROM main.orders
    EXCEPT
    SELECT order_id FROM archive.orders
) AS main_only;

SELECT COUNT(*) AS archive_only_ids
FROM (
    SELECT order_id FROM archive.orders
    EXCEPT
    SELECT order_id FROM main.orders
) AS archive_only;

-- @block 6: Cross-database JOIN
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    a.order_id,
    a.order_date,
    a.status
FROM main.customers AS c
JOIN archive.orders AS a
  ON a.customer_id = c.customer_id
LIMIT 20;

-- @block 7: Archive revenue
SELECT
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS archive_revenue
FROM archive.orders AS o
JOIN archive.order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled';

-- @block 8: TEMP combined table
CREATE TEMP TABLE combined_orders AS
SELECT 'main' AS source, order_id, order_date, status
FROM main.orders
UNION ALL
SELECT 'archive' AS source, order_id, order_date, status
FROM archive.orders;

SELECT source, COUNT(*) AS orders
FROM combined_orders
GROUP BY source;

-- @block 9: Detach
DETACH DATABASE archive;
.databases
