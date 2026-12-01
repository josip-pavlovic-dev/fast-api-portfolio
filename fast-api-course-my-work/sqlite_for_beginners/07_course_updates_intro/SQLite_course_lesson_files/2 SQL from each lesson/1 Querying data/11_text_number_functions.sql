-- SQLite for Beginners - Text and number functions (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- TEXT
SELECT first_name || ' ' || last_name AS full_name,
       UPPER(last_name)  AS last_upper,
       LENGTH(first_name) AS name_len,
       SUBSTR(email, INSTR(email, '@') + 1) AS email_domain
FROM customers
LIMIT 10;

-- PHONE MESSY
SELECT phone FROM customers
WHERE phone IS NOT NULL
LIMIT 12;

-- PHONE CLEAN
SELECT phone,
       REPLACE(REPLACE(REPLACE(REPLACE(phone,
         '(', ''), ')', ''), ' ', ''), '-', '') AS digits
FROM customers
WHERE phone IS NOT NULL
LIMIT 12;

-- MISTAKE INTDIV   (deliberate mistake: this one is wrong on purpose)
SELECT product_name, unit_price, unit_cost,
       CAST(unit_cost AS INTEGER) / CAST(unit_price AS INTEGER) AS cost_ratio
FROM products
LIMIT 8;

-- FIX ROUND
SELECT product_name, unit_price, unit_cost,
       ROUND(unit_cost / unit_price, 2) AS cost_ratio
FROM products
LIMIT 8;
