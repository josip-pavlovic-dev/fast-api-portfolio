-- Oblast 12, lekcija 04: Health checks i repair
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.md
-- CLI health checks:
-- ../../../playground/cli/14_health_checks.txt
-- CLI recover:
-- ../../../playground/cli/15_recover_damaged.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.py
--
-- Pokreni read-only:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/04_health_checks_and_repair.sql

.bail on
.headers on
.mode column

-- @block 1: Live health
PRAGMA quick_check;
PRAGMA integrity_check;
PRAGMA foreign_keys = ON;
SELECT COUNT(*) AS live_foreign_key_errors
FROM pragma_foreign_key_check;

-- @block 2: Kritični broj live podataka
SELECT
    (SELECT COUNT(*) FROM customers) AS customers,
    (SELECT COUNT(*) FROM orders) AS orders,
    (SELECT COUNT(*) FROM products) AS products,
    (SELECT COUNT(*) FROM stores) AS stores,
    (SELECT MAX(order_date) FROM orders) AS latest_order;

-- @block 3: Load test se otvara posebno
-- Zatvori live CLI i pokreni read-only:
-- sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_load_test.db
--
-- Tu pokreni:
-- PRAGMA quick_check;
-- PRAGMA integrity_check;
-- PRAGMA foreign_key_check;
-- SELECT COUNT(*) FROM pragma_foreign_key_check;
--
-- @block 4: Očekivani load-test rezultat
-- integrity_check: ok
-- quick_check: ok
-- foreign_key_errors: 3
-- order_items: 6829
-- missing product_id: 61

-- @block 5: Očekivani orphan redovi
-- order_items row 6827: order_id 13405, line_no 9, product_id 61
-- order_items row 6828: order_id 13409, line_no 9, product_id 61
-- order_items row 6829: order_id 13411, line_no 9, product_id 61

-- @block 6: Probna popravka
-- Napravi kopiju i u novoj kopiji pokreni:
--
-- PRAGMA foreign_keys = ON;
-- BEGIN;
-- DELETE FROM order_items
-- WHERE product_id = 61
--   AND NOT EXISTS (
--       SELECT 1
--       FROM products
--       WHERE product_id = 61
--   );
-- COMMIT;
--
-- PRAGMA integrity_check;
-- PRAGMA foreign_key_check;
-- SELECT COUNT(*) FROM order_items;
-- Očekivano: 6826.

-- @block 7: Damaged check
-- Otvoriti samo read-only i pokrenuti:
-- sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater_damaged.db
-- PRAGMA integrity_check;

-- @block 8: Recovered baza
-- Posle .recover i .read:
-- PRAGMA integrity_check -> ok
-- foreign_key_errors -> 321
-- stores 6
-- employees 41
-- categories 14
-- suppliers 6
-- products 60
-- customers 500
-- orders 3250
-- order_items 6826
