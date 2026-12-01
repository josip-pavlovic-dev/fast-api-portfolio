-- Oblast 07, lekcija 05: pregled i filtriranje kroz SQL
-- Teorija: ../../../07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.md
-- Samo za čitanje. Otvori brightwater_practice.db sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/07_course_updates_intro/05_tour_of_DB_browser_for_SQlite.sql

-- @block Prvih deset kupaca u stabilnom redosledu
SELECT customer_id, first_name, last_name, city, loyalty_tier
FROM customers
ORDER BY customer_id
LIMIT 10;

-- @block Ukupan broj kupaca
SELECT COUNT(*) AS customer_count
FROM customers;
-- Početna kopija: 500.

-- @block Filtriraj kupce iz Denvera
SELECT customer_id, first_name, last_name, city
FROM customers
WHERE city = 'Denver'
ORDER BY customer_id;
-- Početna kopija: 23 reda.

-- @block Broj kupaca iz Denvera
SELECT COUNT(*) AS denver_customers
FROM customers
WHERE city = 'Denver';

-- @block Druga stranica: sledećih deset kupaca po ID-ju
SELECT customer_id, first_name, last_name
FROM customers
ORDER BY customer_id
LIMIT 10 OFFSET 10;

-- @block Primer uspešnog upita sa praznim rezultatom
SELECT customer_id, first_name, last_name
FROM customers
WHERE 0
ORDER BY customer_id;
-- Nula redova je važeći rezultat, ne SQL greška.
