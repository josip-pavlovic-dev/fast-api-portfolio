-- SQLite for Beginners - ALTER TABLE, DROP TABLE and generated columns (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- ADD COL
ALTER TABLE gift_cards ADD COLUMN status TEXT NOT NULL DEFAULT 'Active';
SELECT * FROM gift_cards;

-- RENAME
ALTER TABLE gift_cards RENAME COLUMN code TO card_code;
SELECT card_id, card_code, status FROM gift_cards;

-- GENERATED
CREATE TABLE price_check (
  product_id INTEGER PRIMARY KEY,
  unit_price REAL,
  unit_cost  REAL,
  margin     REAL GENERATED ALWAYS AS (unit_price - unit_cost) STORED
);
INSERT INTO price_check (product_id, unit_price, unit_cost)
SELECT product_id, unit_price, unit_cost FROM products LIMIT 5;
SELECT * FROM price_check;

-- MISTAKE GEN   (deliberate mistake: this one is wrong on purpose)
UPDATE price_check SET margin = 10 WHERE product_id = 1;

-- DROP
DROP TABLE price_check;
