-- Migration 001: STRICT gift_cards and expires_on
.bail on

CREATE TEMP TABLE IF NOT EXISTS _guard_001 (
    v INTEGER,
    CONSTRAINT "migration 001 already applied"
    CHECK (v = 0)
);

INSERT INTO _guard_001
SELECT user_version
FROM pragma_user_version;

PRAGMA foreign_keys = OFF;
PRAGMA legacy_alter_table = ON;
BEGIN;

CREATE TABLE gift_cards_new (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    card_code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now')),
    status TEXT NOT NULL DEFAULT 'Active',
    expires_on TEXT NOT NULL
) STRICT;

INSERT INTO gift_cards_new(
    card_id,
    customer_id,
    card_code,
    balance,
    issued_on,
    status,
    expires_on
)
SELECT
    card_id,
    customer_id,
    card_code,
    balance,
    issued_on,
    status,
    date(issued_on, '+2 years')
FROM gift_cards;

DROP TABLE gift_cards;
ALTER TABLE gift_cards_new RENAME TO gift_cards;

PRAGMA foreign_key_check;
PRAGMA user_version = 1;

COMMIT;

PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;
