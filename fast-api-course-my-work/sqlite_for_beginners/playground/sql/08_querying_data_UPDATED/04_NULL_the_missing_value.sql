-- Oblast 08, lekcija 04: NULL — nedostajuća vrednost
-- Teorija: ../../../08_querying_data_UPDATED/04_NULL_the_missing_value.md
-- Samo za čitanje. Brightwater bazu otvori sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/08_querying_data_UPDATED/04_NULL_the_missing_value.sql

-- @block Namerno pogrešno poređenje: = NULL ne pronalazi nedostajuće vrednosti
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email = NULL
ORDER BY customer_id;

-- @block Ispravno traženje nedostajuće vrednosti
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email IS NULL
ORDER BY customer_id;
-- Početna kopija: 27 kupaca.

-- @block Vrednosti koje nisu NULL
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email IS NOT NULL
ORDER BY customer_id
LIMIT 10;

-- @block COUNT(*) naspram COUNT(kolona)
SELECT COUNT(*) AS all_rows,
       COUNT(email) AS with_email,
       COUNT(loyalty_tier) AS with_tier
FROM customers;
-- Početna kopija: 500, 473, 215.

-- @block Broj nedostajućih vrednosti po kolonama
SELECT COUNT(*) - COUNT(email) AS missing_email,
       COUNT(*) - COUNT(loyalty_tier) AS missing_tier
FROM customers;

-- @block Bar jedno od polja nedostaje; OR svaki red broji najviše jednom
SELECT COUNT(*) AS missing_either
FROM customers
WHERE email IS NULL OR loyalty_tier IS NULL;
-- Početna kopija: 294, ne zbir 27 + 285.

-- @block Oba polja nedostaju; pomaže da se objasni presek
SELECT COUNT(*) AS missing_both
FROM customers
WHERE email IS NULL AND loyalty_tier IS NULL;
-- Početna kopija: 18.

-- @block Zamena NULL-a samo u rezultatu izveštaja
SELECT customer_id,
       COALESCE(loyalty_tier, 'None yet') AS tier,
       IFNULL(email, '(no email)') AS email_for_display
FROM customers
WHERE loyalty_tier IS NULL OR email IS NULL
ORDER BY customer_id
LIMIT 20;

-- @block NULL u računanju i zamena u izrazu
SELECT NULL * 2 AS unknown_product,
       COALESCE(NULL, 0) * 2 AS with_replacement,
       0 * 2 AS actual_zero;

-- @block Vežba: prodavnice bez površine i sve površine uz zamenu za prikaz
SELECT store_id, store_name, sq_ft
FROM stores
WHERE sq_ft IS NULL
ORDER BY store_id;

SELECT store_id, store_name, sq_ft AS stored_value,
       IFNULL(sq_ft, 0) AS display_value
FROM stores
ORDER BY store_id;
