-- SQLite for Beginners - JSON in SQLite (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- JSON EXTRACT
SELECT product_name, attributes,
       json_extract(attributes, '$.material') AS material
FROM products
LIMIT 10;

-- ARROW
SELECT product_name,
       attributes ->> '$.color' AS color
FROM products
WHERE attributes ->> '$.color' IS NOT NULL;

-- MISTAKE ARROW   (deliberate mistake: this one is wrong on purpose)
SELECT product_name
FROM products
WHERE attributes -> '$.color' = 'sand';

-- FIX ARROW
SELECT product_name
FROM products
WHERE attributes ->> '$.color' = 'sand';

-- JSON EACH
SELECT p.product_name, j.key, j.value
FROM products p, json_each(p.attributes) j
WHERE p.product_id <= 4;
