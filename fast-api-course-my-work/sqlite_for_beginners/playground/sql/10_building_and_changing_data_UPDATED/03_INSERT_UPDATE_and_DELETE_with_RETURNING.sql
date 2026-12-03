-- Oblast 10, lekcija 03: INSERT, UPDATE, DELETE i RETURNING
-- Teorija:
-- ../../../10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.py
--
-- Pokreni samo u novoj memorijskoj vezi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/03_INSERT_UPDATE_and_DELETE_with_RETURNING.sql

-- @block 1: Očisti privremene tabele ako se skripta ponovo učitava
DROP TABLE IF EXISTS temp.gift_cards;
DROP TABLE IF EXISTS temp.customers;

-- @block 2: Uključi proveru stranih ključeva
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;

-- @block 3: Napravi probne tabele
CREATE TEMP TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL
);

CREATE TEMP TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL
        REFERENCES customers(customer_id),
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    issued_on TEXT NOT NULL
        DEFAULT (date('now'))
);

-- @block 4: Dodaj kupce i početne kartice
INSERT INTO customers (customer_id, first_name, last_name)
VALUES
    (12, 'Abigail', 'Hall'),
    (48, 'Zoe', 'Taylor'),
    (101, 'Alex', 'Morgan');

INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0002', 75),
    (48, 'BW-GC-0003', 25);

-- @block 5: Pregled početnog stanja
SELECT card_id, customer_id, code, balance, issued_on
FROM gift_cards
ORDER BY card_id;

-- @block 6: INSERT jedne kartice i povratak generisanih vrednosti
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 100)
RETURNING card_id, code, issued_on;

-- @block 7: Prvo potvrdi red koji će UPDATE obraditi
SELECT card_id, code, balance
FROM gift_cards
WHERE code = 'BW-GC-0002';

-- @block 8: Umanji saldo i vrati novu vrednost
UPDATE gift_cards
SET balance = balance - 20
WHERE code = 'BW-GC-0002'
RETURNING code, balance;

-- @block 9: Bezbedna demonstracija opasnog UPDATE-a bez WHERE
BEGIN;

UPDATE gift_cards
SET balance = 0
RETURNING code, balance;

SELECT card_id, code, balance
FROM gift_cards
ORDER BY card_id;

ROLLBACK;

-- @block 10: Proveri da je rollback vratio prethodne salde
SELECT card_id, code, balance
FROM gift_cards
ORDER BY card_id;

-- @block 11: Otkaži karticu i prikaži obrisani red
DELETE FROM gift_cards
WHERE code = 'BW-GC-0003'
RETURNING card_id, code, balance, issued_on;

-- @block 12: Potvrdi da obrisani red više ne postoji
SELECT card_id, code, balance
FROM gift_cards
WHERE code = 'BW-GC-0003';

-- @block 13: Vežba - INSERT više redova u jednoj naredbi
INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0005', 20),
    (48, 'BW-GC-0006', 40)
RETURNING card_id, code;

-- @block 14: Konačni pregled jedinstvenih šifara i salda
SELECT card_id, code, balance, issued_on
FROM gift_cards
WHERE code IN ('BW-GC-0005', 'BW-GC-0006')
ORDER BY code;

-- @block 15: Proveri referencijalni integritet
PRAGMA foreign_key_check;

-- @block 16: Očekivane namerne greške
-- Pokreni zasebno ili ukloni komentar ako želiš da proveriš svaku grešku:
-- INSERT INTO gift_cards (customer_id, code, balance)
-- VALUES (9999, 'BW-GC-ERROR-FK', 50);
-- INSERT INTO gift_cards (customer_id, code, balance)
-- VALUES (12, 'BW-GC-ERROR-CHECK', -10);
-- INSERT INTO gift_cards (customer_id, code, balance)
-- VALUES (48, 'BW-GC-0002', 10);

-- @block 17: Počisti privremene tabele
DROP TABLE IF EXISTS temp.gift_cards;
DROP TABLE IF EXISTS temp.customers;
