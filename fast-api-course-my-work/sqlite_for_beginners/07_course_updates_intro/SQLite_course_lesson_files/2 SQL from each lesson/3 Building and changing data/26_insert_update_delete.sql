-- SQLite for Beginners - INSERT, UPDATE and DELETE, with RETURNING (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- INSERT RETURNING
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 100)
RETURNING card_id, code, issued_on;

-- UPDATE
UPDATE gift_cards
SET balance = balance - 20
WHERE code = 'BW-GC-0002'
RETURNING code, balance;

-- MISTAKE NOWHERE   (deliberate mistake: this one is wrong on purpose)
UPDATE gift_cards
SET balance = 0
RETURNING code, balance;

-- DELETE
DELETE FROM gift_cards
WHERE code = 'BW-GC-0003'
RETURNING *;
