-- Oblast 10, lekcija 05: ALTER TABLE, DROP TABLE i generisane kolone
-- Teorija:
-- ../../../10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.py
--
-- Pokreni samo u novoj memorijskoj vezi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/05_ALTER_TABLE_DROP_TABLE_and_generated_columns.sql

-- @block 1: Očisti privremene tabele ako se skripta ponovo učitava
DROP TABLE IF EXISTS temp.price_check;
DROP TABLE IF EXISTS temp.gift_cards;
DROP TABLE IF EXISTS temp.cards;

-- @block 2: Napravi postojeću gift_cards tabelu
CREATE TEMP TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0)
);

INSERT INTO gift_cards (code, balance)
VALUES ('BW-GC-0001', 30);

-- @block 3: Proveri početnu šemu
PRAGMA table_info(gift_cards);

-- @block 4: Dodaj status sa podrazumevanom vrednošću
ALTER TABLE gift_cards
ADD COLUMN status TEXT NOT NULL DEFAULT 'Active';

-- @block 5: Postojeći red dobija Active
SELECT card_id, code, balance, status
FROM gift_cards;

-- @block 6: Preimenuj code u card_code
ALTER TABLE gift_cards
RENAME COLUMN code TO card_code;

-- @block 7: Proveri novu šemu i podatak
PRAGMA table_info(gift_cards);
SELECT card_id, card_code, balance, status
FROM gift_cards;

-- @block 8: Preimenuj celo tabelarno ime
ALTER TABLE gift_cards
RENAME TO cards;

SELECT card_id, card_code, balance, status
FROM cards;

-- @block 9: Probaj DROP COLUMN status ako je podržano
-- Ovo može da zavisi od SQLite verzije i zavisnih objekata.
-- ALTER TABLE cards DROP COLUMN status;

-- @block 10: Napravi STORED generisanu kolonu
CREATE TEMP TABLE price_check (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL,
    unit_cost REAL,
    margin REAL
        GENERATED ALWAYS AS (unit_price - unit_cost) STORED
);

INSERT INTO price_check (product_id, unit_price, unit_cost)
VALUES
    (1, 39.99, 16.88),
    (2, 34.50, 15.22);

-- @block 11: Proveri generisani margin
SELECT *
FROM price_check
ORDER BY product_id;

-- @block 12: Namerno pogrešan pokušaj ručne izmene
-- Odkomentariši samo ako želiš da proveriš odbijanje greške.
-- Očekivano: cannot update generated column "margin"
-- UPDATE price_check
-- SET margin = 10
-- WHERE product_id = 1;

-- @block 13: Promeni izvor i proveri margin ponovo
UPDATE price_check
SET unit_cost = 15
WHERE product_id = 1;

SELECT *
FROM price_check
ORDER BY product_id;

-- @block 14: Napravi generisanu cenu sa porezom
CREATE TEMP TABLE price_test (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL,
    price_with_tax REAL
        GENERATED ALWAYS AS (
            ROUND(unit_price * 1.08, 2)
        ) STORED
);

INSERT INTO price_test (product_id, unit_price)
VALUES
    (1, 100),
    (2, 29.99);

SELECT *
FROM price_test
ORDER BY product_id;

-- @block 15: Proveri VIRTUAL generisanu kolonu
CREATE TEMP TABLE virtual_margin (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL,
    unit_cost REAL,
    margin REAL
        GENERATED ALWAYS AS (unit_price - unit_cost) VIRTUAL
);

INSERT INTO virtual_margin (product_id, unit_price, unit_cost)
VALUES (1, 50, 20);

UPDATE virtual_margin
SET unit_cost = 25
WHERE product_id = 1;

SELECT *
FROM virtual_margin;

-- @block 16: DROP TABLE u rollback transakciji
BEGIN;

DROP TABLE price_check;

SELECT name
FROM sqlite_temp_schema
WHERE type = 'table'
  AND name = 'price_check';

ROLLBACK;

-- @block 17: Posle ROLLBACK tabele mora ponovo da postoji
SELECT name
FROM sqlite_temp_schema
WHERE type = 'table'
  AND name = 'price_check';

SELECT *
FROM price_check
ORDER BY product_id;

-- @block 18: Trajno uklanjanje probne tabele
DROP TABLE IF EXISTS virtual_margin;
DROP TABLE IF EXISTS price_test;
DROP TABLE IF EXISTS price_check;
DROP TABLE IF EXISTS cards;
