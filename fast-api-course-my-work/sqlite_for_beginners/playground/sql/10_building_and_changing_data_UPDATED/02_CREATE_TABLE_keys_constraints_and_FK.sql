-- Oblast 10, lekcija 02: CREATE TABLE, ključevi i strani ključevi
-- Teorija:
-- ../../../10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.py
--
-- Pokreni samo u novoj memorijskoj vezi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/02_CREATE_TABLE_keys_constraints_and_FK.sql
--
-- Fajl namerno sadrži pojedine neuspešne upise.
-- Pokreće ih svaka SQLite konekcija, ali greške ne menjaju Brightwater ili Chinook bazu.

-- @block 1: Očisti privremene tabele ako se isti fajl ponovo učitava u istoj sesiji
DROP TABLE IF EXISTS temp.store_events;
DROP TABLE IF EXISTS temp.gift_cards;
DROP TABLE IF EXISTS temp.stores;
DROP TABLE IF EXISTS temp.customers;

-- @block 2: Najpre uključi proveru stranih ključeva u ovoj konekciji
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;

-- @block 3: Napravi roditeljsku kupce memorijsku tabelu
CREATE TEMP TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL
);

INSERT INTO customers (customer_id, first_name, last_name)
VALUES
    (12, 'Abigail', 'Hall'),
    (48, 'Zoe', 'Taylor');

-- @block 4: Proveri roditeljsku tabelu
SELECT customer_id, first_name, last_name
FROM customers
WHERE customer_id IN (12, 48)
ORDER BY customer_id;

-- @block 5: Napravi tabelu poklon-kartica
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

-- @block 6: Pregledaj šemu i strani ključ
PRAGMA table_info(gift_cards);
PRAGMA foreign_key_list(gift_cards);

-- @block 7: Pokušaj nepostojećeg kupca
-- Očekivano: FOREIGN KEY constraint failed
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (9999, 'BW-GC-0001', 50);

-- @block 8: Pokušaj negativan saldo
-- Očekivano: CHECK constraint failed: balance >= 0
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', -10);

-- @block 9: Upis validnih kartica
INSERT INTO gift_cards (customer_id, code, balance)
VALUES
    (12, 'BW-GC-0002', 75),
    (48, 'BW-GC-0003', 25);

-- @block 10: Izostavi saldo i datum
INSERT INTO gift_cards (customer_id, code)
VALUES (12, 'BW-GC-0004');

-- @block 11: Proveri preostale redove i podrazumevane vrednosti
SELECT
    card_id,
    customer_id,
    code,
    balance,
    issued_on
FROM gift_cards
ORDER BY card_id;

-- @block 12: Pokušaj ponovljen code
-- Očekivano: UNIQUE constraint failed: gift_cards.code
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (48, 'BW-GC-0002', 10);

-- @block 13: Prikaži postojećih redova sa narušenom referencom
PRAGMA foreign_key_check;

-- @block 14: Napravi roditeljsku tabelu prodavnica
CREATE TEMP TABLE stores (
    store_id INTEGER PRIMARY KEY,
    store_name TEXT NOT NULL
);

INSERT INTO stores (store_id, store_name)
VALUES (1, 'Austin Flagship');

-- @block 15: Napravi tabelu događaja
CREATE TEMP TABLE store_events (
    event_id INTEGER PRIMARY KEY,
    store_id INTEGER NOT NULL
        REFERENCES stores(store_id),
    event_name TEXT NOT NULL
        CHECK (length(trim(event_name)) > 0),
    event_date TEXT NOT NULL
        DEFAULT (date('now'))
);

-- @block 16: Dobro stanje prodavnica i događaj
INSERT INTO store_events (store_id, event_name)
VALUES (1, 'Summer sale');

-- @block 17: Ne postojeća prodavnica
-- Očekivano: FOREIGN KEY constraint failed
INSERT INTO store_events (store_id, event_name)
VALUES (99, 'Grand opening');

-- @block 18: Prazan naziv događaja
-- Očekivano: CHECK constraint failed
INSERT INTO store_events (store_id, event_name)
VALUES (1, '   ');

-- @block 19: Prikaži uspešne događaje i šemu
SELECT
    event_id,
    store_id,
    event_name,
    event_date
FROM store_events
ORDER BY event_id;

PRAGMA table_info(store_events);
PRAGMA foreign_key_list(store_events);
PRAGMA foreign_key_check;

-- @block 20: Počisti privremene tabele
DROP TABLE IF EXISTS temp.store_events;
DROP TABLE IF EXISTS temp.gift_cards;
DROP TABLE IF EXISTS temp.stores;
DROP TABLE IF EXISTS temp.customers;
