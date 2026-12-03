-- Gift_cards setup before migration 001
.bail on

CREATE TABLE IF NOT EXISTS customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT,
    last_name TEXT
);

INSERT OR IGNORE INTO customers(customer_id, first_name, last_name)
VALUES
    (12, 'Customer', '12'),
    (48, 'Customer', '48'),
    (101, 'Customer', '101');

CREATE TABLE IF NOT EXISTS gift_cards (
    card_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    card_code TEXT NOT NULL UNIQUE,
    balance REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
    issued_on TEXT NOT NULL DEFAULT (date('now')),
    status TEXT NOT NULL DEFAULT 'Active'
);

INSERT OR IGNORE INTO gift_cards(
    customer_id,
    card_code,
    balance,
    issued_on,
    status
) VALUES
    (12, 'BW-GC-0002', 65, '2026-09-14', 'Frozen'),
    (48, 'BW-GC-0003', 25, '2026-10-02', 'Active'),
    (101, 'BW-GC-0004', 100, '2026-10-20', 'Active');

PRAGMA user_version = 0;
