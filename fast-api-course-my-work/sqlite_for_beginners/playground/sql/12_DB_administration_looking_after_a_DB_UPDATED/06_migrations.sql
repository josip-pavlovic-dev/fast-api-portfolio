-- Oblast 12, lekcija 06: Migrations
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.md
-- CLI:
-- ../../../playground/cli/17_migrations.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.py
--
-- Pokreni nad odvojenom probnom gift_cards bazom:
--   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_migration.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/06_migrations.sql
--
-- Ne pokreći setup ili migracije nad Brightwater originalom.

.bail on

-- @block 1: Setup gift_cards and customers
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/gift_cards_setup.sql

PRAGMA user_version;
PRAGMA table_info(gift_cards);
SELECT * FROM gift_cards;

-- @block 2: Migration 001
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_001.sql

PRAGMA user_version;
PRAGMA table_info(gift_cards);
PRAGMA foreign_key_check;
SELECT card_code, issued_on, expires_on
FROM gift_cards
ORDER BY card_id;

-- @block 3: Migration 002
.read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_002.sql

PRAGMA user_version;
PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA table_info(gift_cards);
SELECT * FROM gift_cards
ORDER BY card_id;

-- @block 4: Guard repeat examples
-- Na verziji 2 ova komanda mora da padne guard-om:
-- .read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_001.sql
-- Migration 002 ponovo na verziji 2 mora da padne guard-om:
-- .read fast-api-course-my-work/sqlite_for_beginners/playground/migrations/12_06/migration_002.sql

-- @block 5: Invalid status test
-- Postavi ovo u probnoj transakciji i očekuj CHECK grešku:
-- BEGIN;
-- INSERT INTO gift_cards(
--     card_id, customer_id, card_code, balance, issued_on, status, expires_on
-- ) VALUES (
--     4, 12, 'BW-GC-INVALID', 10, '2026-12-03', 'Unknown', '2028-12-03'
-- );
-- ROLLBACK;
