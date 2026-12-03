-- Oblast 10, lekcija 04: UPSERT, ON CONFLICT i DO NOTHING
-- Teorija:
-- ../../../10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.py
--
-- Pokreni samo u novoj memorijskoj vezi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/04_UPSERT_insert_or_update_in_one_step.sql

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
    (101, 'Alex', 'Morgan');

INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0002', 40),
    (101, 'BW-GC-0004', 0);

-- @block 5: Proveri početno stanje
SELECT card_id, customer_id, code, balance
FROM gift_cards
ORDER BY card_id;

-- @block 6: Namerno pogrešan običan INSERT
-- Odkomentariši samo ako želiš da proveriš jedinstveni konflikt.
-- Očekivano: UNIQUE constraint failed: gift_cards.code
-- INSERT INTO gift_cards (customer_id, code, balance)
-- VALUES (101, 'BW-GC-0004', 30);

-- @block 7: UPSERT koji dodaje saldo
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO UPDATE SET
    balance = gift_cards.balance + excluded.balance
RETURNING code, balance;

-- @block 8: DO NOTHING za postojeći kod
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO NOTHING
RETURNING code, balance;

-- @block 9: Proveri saldo posle DO NOTHING
SELECT code, balance
FROM gift_cards
WHERE code = 'BW-GC-0004';

-- @block 10: Postavi karticu 0002 na tačno 40
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', 40)
ON CONFLICT (code)
DO UPDATE SET
    balance = excluded.balance
RETURNING code, balance;

-- @block 11: UPSERT za novi kod
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-NEW', 25)
ON CONFLICT (code)
DO UPDATE SET
    balance = gift_cards.balance + excluded.balance
RETURNING card_id, code, balance;

-- @block 12: Konačno stanje
SELECT card_id, customer_id, code, balance, issued_on
FROM gift_cards
ORDER BY card_id;

-- @block 13: Proveri referencijalni integritet
PRAGMA foreign_key_check;

-- @block 14: INSERT OR REPLACE je opasan primer i ostaje komentarisan
-- INSERT OR REPLACE INTO gift_cards (customer_id, code, balance)
-- VALUES (101, 'BW-GC-0004', 30);

-- @block 15: Počisti privremene tabele
DROP TABLE IF EXISTS temp.gift_cards;
DROP TABLE IF EXISTS temp.customers;
