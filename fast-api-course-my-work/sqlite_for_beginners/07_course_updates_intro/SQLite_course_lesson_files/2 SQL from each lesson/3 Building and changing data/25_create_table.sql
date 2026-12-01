-- SQLite for Beginners - CREATE TABLE: keys, constraints and foreign keys (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- CREATE
CREATE TABLE gift_cards (
  card_id     INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
  code        TEXT NOT NULL UNIQUE,
  balance     REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
  issued_on   TEXT NOT NULL DEFAULT (date('now'))
);

-- FK ERROR
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (9999, 'BW-GC-0001', 50);

-- CHECK
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', -10);

-- GOOD
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (12, 'BW-GC-0002', 75), (48, 'BW-GC-0003', 25);
SELECT * FROM gift_cards;
