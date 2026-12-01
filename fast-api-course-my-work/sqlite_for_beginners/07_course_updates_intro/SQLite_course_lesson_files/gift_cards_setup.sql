-- Change a live database setup: the gift_cards table as it was at the end of the Transactions lesson.
-- Run on a PRACTICE COPY:  copy brightwater.db gift_cards_practice.db
--                          sqlite3 gift_cards_practice.db ".read gift_cards_setup.sql"
CREATE TABLE IF NOT EXISTS gift_cards (
  card_id     INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
  card_code   TEXT NOT NULL UNIQUE,
  balance     REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
  issued_on   TEXT NOT NULL DEFAULT (date('now')),
  status      TEXT NOT NULL DEFAULT 'Active'
);
INSERT OR IGNORE INTO gift_cards (customer_id, card_code, balance, issued_on, status) VALUES
  (12,  'BW-GC-0002', 65,  '2026-09-14', 'Frozen'),
  (48,  'BW-GC-0003', 25,  '2026-10-02', 'Active'),
  (101, 'BW-GC-0004', 100, '2026-10-20', 'Active');
