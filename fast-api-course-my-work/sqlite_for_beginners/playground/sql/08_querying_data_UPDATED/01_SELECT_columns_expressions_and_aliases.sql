-- Oblast 08, lekcija 01: SELECT, kolone, izrazi i aliasi
-- Teorija: ../../../08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/01_SELECT_columns_expressions_and_aliases.sql

-- @block Brzi pregled prvih pet proizvoda
SELECT *
FROM products
ORDER BY product_id
LIMIT 5;

-- @block Izaberi samo potrebne kolone
SELECT product_id, product_name, unit_price, unit_cost
FROM products
ORDER BY product_id
LIMIT 5;

-- @block Izrazi i aliasi u rezultatu
SELECT
    product_id,
    product_name,
    unit_price - unit_cost AS margin,
    ROUND((unit_price - unit_cost) * 100.0 / unit_price, 1) AS margin_pct
FROM products
ORDER BY product_id
LIMIT 8;

-- @block Filtriraj po izrazu, ne oslanjajući se na alias u WHERE-u
SELECT product_id, product_name, ROUND(unit_price - unit_cost, 2) AS margin
FROM products
WHERE unit_price - unit_cost > 50
ORDER BY product_id;
-- U početnoj kopiji: 18 proizvoda.

-- Pogrešan naziv aliasa `margn` namerno nije aktivan SQL:
-- SELECT product_name, unit_price - unit_cost AS margin
-- FROM products
-- WHERE margn > 50;

-- @block Vežba: cena uvećana za 8%, zaokružena na dve decimale
SELECT product_name, unit_price,
       ROUND(unit_price * 1.08, 2) AS price_with_tax
FROM products
ORDER BY product_id
LIMIT 3;
-- Ovo je izračunata vrednost u rezultatu; ne menja unit_price u tabeli.
