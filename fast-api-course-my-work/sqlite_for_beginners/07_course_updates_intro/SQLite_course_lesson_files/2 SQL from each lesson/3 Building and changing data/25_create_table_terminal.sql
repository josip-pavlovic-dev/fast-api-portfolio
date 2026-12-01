-- SQLite for Beginners - CREATE TABLE: keys, constraints and foreign keys (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Click Write Changes in DB Browser first, so sqlite3 can use the file.

-- C:\> sqlite3 brightwater.db
-- Setup used in the video: .mode table
CREATE TABLE IF NOT EXISTS gift_cards (
  card_id     INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
  code        TEXT NOT NULL UNIQUE,
  balance     REAL NOT NULL DEFAULT 0 CHECK (balance >= 0),
  issued_on   TEXT NOT NULL DEFAULT (date('now')));
INSERT INTO gift_cards (customer_id, code, balance) VALUES (9999, 'BW-GC-0001', 50);
SELECT * FROM gift_cards;
DELETE FROM gift_cards WHERE customer_id = 9999;
PRAGMA foreign_keys = ON;
INSERT INTO gift_cards (customer_id, code, balance) VALUES (9999, 'BW-GC-0001', 50);
