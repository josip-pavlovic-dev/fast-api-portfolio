-- Change a live database: migration 1 for gift_cards (rebuild method)
--   * card_code must be TEXT in a STRICT table
--   * every card gets an expiry date that can't be empty (issued_on + 2 years)
-- Test on a copy first:  sqlite3 gift_cards_practice.db ".read migration_gift_cards.sql"
.bail on
.print Gift card migration: checking schema version...
-- Guard: only continue when user_version is 0 (the version before this one)
CREATE TEMP TABLE IF NOT EXISTS _guard (v INTEGER, CONSTRAINT "gift card migration already applied" CHECK (v = 0));
INSERT INTO _guard SELECT user_version FROM pragma_user_version;
PRAGMA foreign_keys = OFF;
-- Let the rename in step 5 work even if one of your own views (for example
-- v_customer_orders from the Views lesson) mentions this table. The views keep working,
-- because the rebuilt table has the same name.
PRAGMA legacy_alter_table = ON;
-- 1. Start a transaction
BEGIN;
-- 2. Create the new table with the new design
CREATE TABLE gift_cards_new (
  card_id     INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
  card_code   TEXT NOT NULL UNIQUE,
  balance     REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
  issued_on   TEXT NOT NULL DEFAULT (date('now')),
  status      TEXT NOT NULL DEFAULT 'Active',
  expires_on  TEXT NOT NULL
) STRICT;
-- 3. Copy the data across
INSERT INTO gift_cards_new (card_id, customer_id, card_code, balance, issued_on, status, expires_on)
SELECT card_id, customer_id, card_code, balance, issued_on, status, date(issued_on, '+2 years')
FROM gift_cards;
-- 4. Drop the old table
DROP TABLE gift_cards;
-- 5. Rename the new one
ALTER TABLE gift_cards_new RENAME TO gift_cards;
-- 6. Recreate indexes, triggers and views that used the old table (none yet)
-- 7. Make sure nothing broke (must return no rows)
PRAGMA foreign_key_check;
-- 8. Record the new version
PRAGMA user_version = 1;
-- 9. Commit
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;
.print Gift card migration complete: schema is now version 1.
