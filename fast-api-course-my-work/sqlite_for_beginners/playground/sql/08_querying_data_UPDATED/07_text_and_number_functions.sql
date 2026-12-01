-- Oblast 08, lekcija 07: tekstualne i numeričke funkcije
-- Teorija: ../../../08_querying_data_UPDATED/07_text_and_number_functions.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/07_text_and_number_functions.sql

-- @block Spoji ime, pretvori prezime i prikaži dužinu imena i email domen
SELECT customer_id,
       first_name || ' ' || last_name AS full_name,
       UPPER(last_name) AS last_upper,
       LENGTH(first_name) AS name_len,
       CASE WHEN INSTR(email, '@') > 0
            THEN SUBSTR(email, INSTR(email, '@') + 1)
            ELSE NULL
       END AS email_domain
FROM customers
ORDER BY customer_id
LIMIT 10;

-- @block Telefon u originalnom obliku
SELECT customer_id, phone
FROM customers
WHERE phone IS NOT NULL
ORDER BY customer_id
LIMIT 12;

-- @block Ukloni zagrade, razmake i crtice iz prikaza telefona
SELECT customer_id, phone,
       REPLACE(REPLACE(REPLACE(REPLACE(phone,
           '(', ''), ')', ''), ' ', ''), '-', '') AS digits
FROM customers
WHERE phone IS NOT NULL
ORDER BY customer_id
LIMIT 12;
-- U početnoj kopiji svih 401 nenull telefona daju po 10 cifara ovim pravilom.
-- Ovo nije opšta provera validnosti telefonskih brojeva.

-- @block Namerno celobrojno deljenje gubi decimalni deo
SELECT product_id, product_name, unit_price, unit_cost,
       CAST(unit_cost AS INTEGER) / CAST(unit_price AS INTEGER) AS cost_ratio
FROM products
ORDER BY product_id
LIMIT 8;

-- @block Realno deljenje, odnos i procenat zaokruženi na kraju
SELECT product_id, product_name, unit_price, unit_cost,
       ROUND(unit_cost / unit_price, 2) AS cost_ratio,
       ROUND(100.0 * unit_cost / unit_price, 2) AS cost_percent
FROM products
ORDER BY product_id
LIMIT 8;

-- @block Vežba: naziv proizvoda velikim slovima i SKU u zagradi
SELECT product_id,
       UPPER(product_name) || ' (' || sku || ')' AS label
FROM products
ORDER BY product_id;

-- @block Vežba: cena zaokružena na najbliži ceo iznos
SELECT product_id, product_name, unit_price,
       ROUND(unit_price) AS price_rounded
FROM products
ORDER BY product_id;

-- @block Ispitaj UTF-8/SQLite tekstualne funkcije i deljenje nulom
SELECT UPPER('čaj') AS sqlite_upper,
       LOWER('ČAJ') AS sqlite_lower,
       LENGTH('čaj') AS codepoint_count,
       10.0 / 0 AS division_by_zero;
-- U ugrađenom SQLite-u očekuj čAJ, Čaj, 3 i NULL.
-- UPPER/LOWER bez ICU menjaju ASCII slova, ne vrše Unicode case mapping za č/Č.
