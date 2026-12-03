-- Oblast 12, lekcija 05: Maintenance
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.md
-- CLI:
-- ../../../playground/cli/16_maintenance.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.py
--
-- Prvo napravi probnu kopiju i otvori je:
--   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/maintenance/12_05/brightwater_maintenance.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/05_maintenance.sql
--
-- Skripta menja probnu kopiju. Ne pokreći je nad live ili originalnom bazom.

.bail on

-- @block 1: Pre maintenance
PRAGMA page_count;
PRAGMA page_size;
PRAGMA freelist_count;

SELECT
    page_count * page_size AS bytes
FROM pragma_page_count(), pragma_page_size();

-- @block 2: Stari redovi i stavke
SELECT COUNT(*) AS before_2026_orders
FROM orders
WHERE order_date < '2026-01-01';

SELECT COUNT(*) AS before_2026_items
FROM order_items
WHERE order_id IN (
    SELECT order_id
    FROM orders
    WHERE order_date < '2026-01-01'
);

-- @block 3: Delete u transakciji
PRAGMA foreign_keys = ON;

BEGIN;

DELETE FROM order_items
WHERE order_id IN (
    SELECT order_id
    FROM orders
    WHERE order_date < '2026-01-01'
);

DELETE FROM orders
WHERE order_date < '2026-01-01';

COMMIT;

-- @block 4: Posle DELETE-a pre VACUUM-a
PRAGMA page_count;
PRAGMA freelist_count;

-- @block 5: VACUUM
VACUUM;

PRAGMA page_count;
PRAGMA freelist_count;

SELECT
    page_count * page_size AS bytes
FROM pragma_page_count(), pragma_page_size();

-- @block 6: Health check
PRAGMA integrity_check;
PRAGMA foreign_key_check;

-- @block 7: ANALYZE i statistike
ANALYZE;

SELECT *
FROM sqlite_stat1
ORDER BY tbl, idx;

PRAGMA optimize;

-- @block 8: Otkazane porudžbine u drugoj probnoj kopiji
-- Napravi zasebnu kopiju i pokreni:
--
-- BEGIN;
-- DELETE FROM order_items
-- WHERE order_id IN (
--     SELECT order_id
--     FROM orders
--     WHERE status = 'Cancelled'
-- );
-- DELETE FROM orders
-- WHERE status = 'Cancelled';
-- COMMIT;
--
-- VACUUM;
-- PRAGMA page_count;
-- PRAGMA freelist_count;
