-- Oblast 10, lekcija 06: BEGIN, COMMIT, ROLLBACK i SAVEPOINT
-- Teorija:
-- ../../../10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.py
--
-- Pokreni samo u novoj memorijskoj vezi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/06_transactions_BEGIN_COMMIT_ROLLBACK_and_SAVEPOINT.sql

-- @block 1: Napravi probnu tabelu
DROP TABLE IF EXISTS temp.gift_cards;

CREATE TEMP TABLE gift_cards (
    card_id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0
        CHECK (balance >= 0),
    status TEXT NOT NULL DEFAULT 'Active'
);

INSERT INTO gift_cards (code, balance, status)
VALUES
    ('BW-GC-0002', 40, 'Active'),
    ('BW-GC-0004', 100, 'Active');

-- @block 2: Opasna izmena i ROLLBACK
BEGIN;

UPDATE gift_cards
SET status = 'Frozen';

SELECT code, status
FROM gift_cards
ORDER BY code;

ROLLBACK;

SELECT code, status
FROM gift_cards
ORDER BY code;

-- @block 3: Ispravna izmena i COMMIT
BEGIN;

UPDATE gift_cards
SET status = 'Frozen'
WHERE code = 'BW-GC-0002';

SELECT code, status
FROM gift_cards
ORDER BY code;

COMMIT;

SELECT code, status
FROM gift_cards
ORDER BY code;

-- @block 4: Savepoint i rollback samo jednog koraka
BEGIN;

UPDATE gift_cards
SET balance = balance + 25
WHERE code = 'BW-GC-0002';

SAVEPOINT before_topup;

UPDATE gift_cards
SET balance = balance + 500
WHERE code = 'BW-GC-0004';

SELECT code, balance
FROM gift_cards
ORDER BY code;

ROLLBACK TO before_topup;

RELEASE before_topup;

COMMIT;

SELECT code, balance
FROM gift_cards
ORDER BY code;

-- @block 5: Delete u transakciji i ROLLBACK
BEGIN;

DELETE FROM gift_cards;

SELECT COUNT(*) AS remaining
FROM gift_cards;

ROLLBACK;

SELECT COUNT(*) AS remaining
FROM gift_cards;

-- @block 6: Provera greške i ROLLBACK
BEGIN;

UPDATE gift_cards
SET balance = balance + 10
WHERE code = 'BW-GC-0002';

-- Namerni pokušaj negativnog salda:
-- Odkomentariši samo ako želiš da proveriš odbijanje CHECK ograničenja.
-- UPDATE gift_cards
-- SET balance = -10
-- WHERE code = 'BW-GC-0004';

ROLLBACK;

-- @block 7: Konačna provera
SELECT code, balance, status
FROM gift_cards
ORDER BY code;

-- @block 8: Počisti probnu tabelu
DROP TABLE IF EXISTS temp.gift_cards;
