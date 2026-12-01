-- Oblast 09, lekcija 02: INNER JOIN
-- Teorija: ../../../09_joining_and_relationships_UPDATED/02_INNER_JOIN.md
-- Svi primeri su za čitanje. Koristi SQLTools konekciju ka Brightwater
-- radnoj kopiji ili CLI otvoren nad brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/02_INNER_JOIN.sql
--
-- SQLTools: pokreni pojedinačni -- @block ili označeni upit.

-- @block Vežba 1: Porudžbine sa imenima kupaca
SELECT
    o.order_id,
    o.order_date,
    c.first_name,
    c.last_name
FROM orders AS o
INNER JOIN customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;

-- U početnoj kopiji prvi redovi počinju porudžbinama 10001-10005.
-- Bez ORDER BY redosled nije garantovan.

-- @block Vežba 2: Uporedi sve porudžbine, poklapanja i nedostajući customer_id
SELECT COUNT(*) AS all_orders
FROM orders;

SELECT COUNT(*) AS orders_with_matching_customer
FROM orders AS o
INNER JOIN customers AS c
    ON c.customer_id = o.customer_id;

SELECT COUNT(*) AS orders_without_customer_id
FROM orders
WHERE customer_id IS NULL;

SELECT COUNT(*) AS orders_with_non_null_customer_id
FROM orders
WHERE customer_id IS NOT NULL;

-- U početnoj kopiji: 3413 ukupno, 2941 poklapanje i 472 sa NULL customer_id.
-- Isti broj nenull ključeva i poklapanja važi za ovu kopiju; nije opšta
-- garancija da svaki nenull ključ u bilo kojoj bazi ima roditeljski red.

-- @block Provera postojećih FK grešaka (može vratiti nula ili više redova)
PRAGMA foreign_key_check;

-- @block Vežba 3: Porudžbina 10500, stavke i nazivi proizvoda
SELECT
    o.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM orders AS o
INNER JOIN order_items AS oi
    ON oi.order_id = o.order_id
INNER JOIN products AS p
    ON p.product_id = oi.product_id
WHERE o.order_id = 10500
ORDER BY oi.line_no;

-- Očekivano: Linen Napkins Set of 4, količina 2, cena stavke 24 po jedinici.

-- @block Vežba 4: Namerno dvosmislen primer (ne pokreći)
-- Oba spojena izvora imaju unit_price, pa bi SQLite prijavio:
-- ambiguous column name: unit_price
-- SELECT order_id, product_name, quantity, unit_price
-- FROM order_items AS oi
-- INNER JOIN products AS p
--     ON p.product_id = oi.product_id;

-- @block Vežba 4: Ispravka — prefiksiraj kolone aliasom tabele
SELECT
    oi.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM order_items AS oi
INNER JOIN products AS p
    ON p.product_id = oi.product_id
ORDER BY oi.order_id, oi.line_no
LIMIT 10;

-- oi.unit_price je cena sa stavke porudžbine; p.unit_price je cena kataloga.

-- @block Vežba 5: Svi proizvodi i njihove kategorije
SELECT
    p.product_name,
    c.category_name
FROM products AS p
INNER JOIN categories AS c
    ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name;

-- @block Vežba 5: Broj proizvoda koji imaju poklapanje kategorije
SELECT COUNT(*) AS matched_product_rows
FROM products AS p
INNER JOIN categories AS c
    ON c.category_id = p.category_id;

-- U početnoj kopiji svih 60 proizvoda ima odgovarajuću kategoriju.

-- @block Vežba 7: Jedna porudžbina može dati više redova — po stavci
SELECT
    o.order_id,
    oi.line_no,
    p.product_name,
    oi.quantity
FROM orders AS o
INNER JOIN order_items AS oi
    ON oi.order_id = o.order_id
INNER JOIN products AS p
    ON p.product_id = oi.product_id
WHERE o.order_id = 10001
ORDER BY oi.line_no;

-- order_id se ponavlja jer porudžbina 10001 sadrži više stavki.

-- @block Ivični slučaj: NULL se ne poklapa pomoću operatora =
SELECT
    NULL = NULL AS null_equals_null,
    typeof(NULL = NULL) AS comparison_result_type;

-- Poređenje ne daje TRUE; rezultat je NULL, pa INNER JOIN ne vraća taj par.
