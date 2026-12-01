-- SQLite for Beginners - UPSERT: insert or update in one step (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- MISTAKE DUP   (deliberate mistake: this one is wrong on purpose)
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30);

-- UPSERT
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code)
DO UPDATE SET balance = balance + excluded.balance
RETURNING code, balance;

-- IGNORE
INSERT INTO gift_cards (customer_id, code, balance)
VALUES (101, 'BW-GC-0004', 30)
ON CONFLICT (code) DO NOTHING;
SELECT code, balance FROM gift_cards;
