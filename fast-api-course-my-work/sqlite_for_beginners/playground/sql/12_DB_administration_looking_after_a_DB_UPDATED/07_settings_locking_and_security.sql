-- Oblast 12, lekcija 07: Settings, locking i security
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.md
-- CLI:
-- ../../../playground/cli/18_settings_locking_security.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.py
--
-- Pokreni samo nad probnom settings kopijom:
--   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/settings/12_07/brightwater_settings.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/07_settings_locking_and_security.sql
--
-- Ne pokreći write PRAGMA i UPDATE nad originalnom ili radnom bazom.

.bail on
.headers on
.mode column

-- @block 1: Pre settings
PRAGMA busy_timeout;
PRAGMA journal_mode;
PRAGMA locking_mode;
PRAGMA synchronous;
PRAGMA foreign_keys;
PRAGMA cache_size;

-- @block 2: Per-connection busy timeout
PRAGMA busy_timeout = 5000;
PRAGMA busy_timeout;

-- @block 3: WAL mode
PRAGMA journal_mode = WAL;
PRAGMA journal_mode;

-- @block 4: Synchronous i foreign keys
PRAGMA synchronous = NORMAL;
PRAGMA synchronous;
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;

-- @block 5: Locking i cache
PRAGMA locking_mode = NORMAL;
PRAGMA locking_mode;
PRAGMA cache_size = -2000;
PRAGMA cache_size;

-- @block 6: Kratka write transakcija
BEGIN IMMEDIATE;
UPDATE stores
SET sq_ft = sq_ft
WHERE store_id = 1;
COMMIT;

-- @block 7: Health i read
SELECT COUNT(*) AS customers FROM customers;
SELECT COUNT(*) AS orders FROM orders;
PRAGMA foreign_key_check;
PRAGMA integrity_check;

-- @block 8: Optimize
PRAGMA optimize;

-- @block 9: Query-only redovni test
-- Ne pokreće se u istoj transakciji kao write:
-- PRAGMA query_only = ON;
-- SELECT COUNT(*) FROM customers;
-- PRAGMA query_only = OFF;

-- @block 10: Read-only CLI test
-- Zatvori ovu sesiju i pokreni:
-- sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/settings/12_07/brightwater_settings.db
-- SELECT COUNT(*) FROM customers;
-- UPDATE customers SET loyalty_tier='Gold' WHERE customer_id=1;
-- Očekivana greška: attempt to write a readonly database
