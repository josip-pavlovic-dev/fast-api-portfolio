-- Oblast 10, lekcija 01: tipovi podataka, afinitet i STRICT tabele
-- Teorija: ../../../10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.md
-- SQLAlchemy: ../../../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.py
--
-- Ova skripta menja samo TEMP tabele u trenutnoj konekciji.
-- Pokreni je u novoj memorijskoj SQLite sesiji:
--   sqlite3 :memory:
-- Zatim u SQLite CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/01_data_types_type_affinity_and_STRICT_tables.sql
--
-- Dozvoljeno je pokrenuti ceo fajl u :memory: sesiji. Komentarisani
-- INSERT blokovi su namerno greške koje treba proveriti jedan po jedan.

-- @block 1: Proveri verziju pre STRICT tabela
SELECT sqlite_version() AS sqlite_version;

-- @block 2: Storage classes
SELECT
    typeof(42) AS integer_class,
    typeof(4.2) AS real_class,
    typeof('42') AS text_class,
    typeof(NULL) AS null_class,
    typeof(X'00') AS blob_class;

-- Očekivano: integer, real, text, null, blob.

-- @block 3: Obična tabela i INTEGER afinitet
DROP TABLE IF EXISTS temp.tloose;
CREATE TEMP TABLE tloose (
    n INTEGER
);

INSERT INTO tloose (n)
VALUES
    (1),
    ('2'),
    ('three');

SELECT
    n,
    typeof(n) AS storage_class
FROM tloose;

-- Očekivano: 1/integer, 2/integer i three/text.
-- '3' bi se mogao pretvoriti u celobrojni broj, dok 'three' ostaje tekst.

-- @block 4: STRICT tabela sa INTEGER kolonom
DROP TABLE IF EXISTS temp.tstrict;
CREATE TEMP TABLE tstrict (
    n INTEGER
) STRICT;

INSERT INTO tstrict (n)
VALUES
    (3),
    ('2'),
    (42.0);

SELECT
    n,
    typeof(n) AS storage_class
FROM tstrict;

-- Očekivano: 3/integer, 2/integer i 42/integer.
-- 42.0 gubi realnu klasu bez gubitka numeričke celobrojne vrednosti.

-- @block 4A: Namerno neuspešni INTEGER upisi
-- Pokreni svaki pojedinačni upis samo ako želiš da proveriš odbijanje.
-- INSERT INTO tstrict (n) VALUES ('three');
-- INSERT INTO tstrict (n) VALUES (42.5);

-- @block 5: STRICT tabela sa REAL kolonom
DROP TABLE IF EXISTS temp.price_test;
CREATE TEMP TABLE price_test (
    price REAL
) STRICT;

INSERT INTO price_test (price)
VALUES
    (9.99),
    (10),
    ('10');

SELECT
    price,
    typeof(price) AS storage_class
FROM price_test;

-- Očekivano: 9.99/real, 10.0/real i 10.0/real.
-- INTEGER 10 i numerički TEXT '10' se u REAL koloni mogu konvertovati.

-- @block 5A: Namerno neuspešan REAL upis
-- 'ten' se ne može konvertovati u REAL, pa ovaj upis treba odbiti.
-- INSERT INTO price_test (price) VALUES ('ten');

-- @block 6: NULL i prazan tekst
SELECT
    typeof(NULL) AS null_class,
    typeof('') AS empty_text_class,
    NULL IS NULL AS null_is_null,
    '' IS NULL AS empty_text_is_null;

-- NULL i prazni tekst imaju različite klase i različito poređenje.

-- @block 7: REAL nije tačan novčani tip
SELECT
    0.1 + 0.2 AS real_sum,
    typeof(0.1 + 0.2) AS real_sum_class;

-- REAL može pokazati binarnu aproksimaciju. Za tačan novčani iznos
-- razmisliti o celim centima ili decimalnom dizajnu sa jasnim pravilima.

-- @block 8: Počisti TEMP tabele
DROP TABLE IF EXISTS temp.tloose;
DROP TABLE IF EXISTS temp.tstrict;
DROP TABLE IF EXISTS temp.price_test;
