-- Oblast 07, lekcija 03: provera alata i prvi Brightwater upit
-- Teorija: ../../../07_course_updates_intro/03_set_up_sqlite.md
-- Samo za čitanje. Otvori brightwater_practice.db sa -readonly.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/07_course_updates_intro/03_set_up_sqlite.sql

-- @block Proveri SQLite verziju klijenta koji izvršava upit
SELECT sqlite_version() AS sqlite_version;

-- @block Prvi upit: prikaži prodavnice abecednim redom
SELECT store_name, city, state
FROM stores
ORDER BY store_name;

-- Očekivano: 6 prodavnica.
