-- Change a live database, exercise answer: migration 2 for gift_cards
--   * status must be 'Active', 'Frozen' or 'Expired'
-- Only runs when user_version is 1, then sets it to 2.
.bail on
.print Migration 2: checking schema version...
CREATE TEMP TABLE IF NOT EXISTS _guard2 (v INTEGER, CONSTRAINT "migration 2 needs version 1" CHECK (v = 1));
INSERT INTO _guard2 SELECT user_version FROM pragma_user_version;
PRAGMA foreign_keys = OFF;
-- Let the rename in step 5 work even if one of your own views (for example
-- v_customer_orders from the Views lesson) mentions this table. The views keep working,
-- because the rebuilt table has the same name.
PRAGMA legacy_alter_table = ON;
BEGIN;
CREATE TABLE gift_cards_new (
  card_id     INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
  card_code   TEXT NOT NULL UNIQUE,
  balance     REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
  issued_on   TEXT NOT NULL DEFAULT (date('now')),
  status      TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Frozen', 'Expired')),
  expires_on  TEXT NOT NULL
) STRICT;
INSERT INTO gift_cards_new SELECT card_id, customer_id, card_code, balance, issued_on, status, expires_on FROM gift_cards;
DROP TABLE gift_cards;
ALTER TABLE gift_cards_new RENAME TO gift_cards;
PRAGMA foreign_key_check;
PRAGMA user_version = 2;
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;
.print Migration 2 complete: schema is now version 2.
