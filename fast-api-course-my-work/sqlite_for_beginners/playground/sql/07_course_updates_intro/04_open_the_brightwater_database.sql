-- Oblast 07, lekcija 04: otvori i upoznaj Brightwater bazu
-- Teorija: ../../../07_course_updates_intro/04_open_the_brightwater_database.md
-- Samo za čitanje. Otvori brightwater_practice.db sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/07_course_updates_intro/04_open_the_brightwater_database.sql

-- @block Proveri deklaracije kolona
PRAGMA table_info(orders);

-- @block Pregled prodavnica
SELECT store_id, store_name, city, state, sq_ft
FROM stores
ORDER BY store_id;

-- @block Pogledaj kategorije bez roditelja
SELECT category_id, category_name, parent_id
FROM categories
WHERE parent_id IS NULL
ORDER BY category_id;

-- @block Pogledaj kategorije sa roditeljem
SELECT category_id, category_name, parent_id
FROM categories
WHERE parent_id IS NOT NULL
ORDER BY category_id;

-- @block Sažetak veličine skupa podataka
SELECT 'stores' AS table_name, COUNT(*) AS row_count FROM stores
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items;

-- Početni brojevi: 6 prodavnica, 500 kupaca, 3413 porudžbina, 6826 stavki.
