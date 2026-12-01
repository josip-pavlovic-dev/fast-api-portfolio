-- Oblast 09, lekcija 09: UNION, INTERSECT i EXCEPT
-- Teorija: ../../../09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/09_UNION_INTERSECT_AND_EXCEPT.sql

-- @block Vežba 1: Jedinstveni parovi grad/država (UNION)
SELECT city, state
FROM stores
UNION
SELECT city, state
FROM customers
ORDER BY state, city
LIMIT 15;

-- U celoj kombinaciji ima 21 različit par; prvih 15 se prikazuje.
-- Neki redovi imaju NULL city; parovi se deduplikuju kao celina.

-- @block Vežba 2: UNION uklanja duplikate, UNION ALL ih čuva
SELECT COUNT(*) AS union_all_rows
FROM (
    SELECT city, state FROM stores
    UNION ALL
    SELECT city, state FROM customers
);

-- Očekivano: 506 redova sa UNION ALL (6 prodavnica + 500 kupaca).

-- @block Vežba 3: Gradovi prisutni i među prodavnicama i među kupcima
SELECT city
FROM stores
INTERSECT
SELECT city
FROM customers
ORDER BY city;

-- Očekivano: Atlanta, Austin, Boston, Chicago, Denver i Portland.

-- @block Vežba 3: Poredi lokacije po gradu i državi
SELECT city, state
FROM stores
INTERSECT
SELECT city, state
FROM customers
ORDER BY state, city;

-- Očekivano: šest parova grad/država; ovo izbegava spajanje
-- istoimenih gradova iz različitih država.

-- @block Vežba 4: Proizvodi koji nisu prodati (EXCEPT)
SELECT product_id
FROM products
EXCEPT
SELECT product_id
FROM order_items
ORDER BY product_id;

-- Očekivano: product_id 46 i 56.

-- @block Vežba 5: Jedna lista zaposlenih i kupaca (UNION ALL)
SELECT
    first_name,
    last_name,
    'employee' AS person_type
FROM employees
UNION ALL
SELECT
    first_name,
    last_name,
    'customer' AS person_type
FROM customers
ORDER BY last_name, first_name, person_type;

-- Očekivano: 541 red — svih 41 zaposlenih i 500 kupaca.

-- Neispravan primer iz transkripta (namerno ostavljen kao komentar):
-- SELECT city, state FROM stores
-- UNION
-- SELECT city FROM customers;
-- Leva i desna strana moraju imati isti broj kolona.
