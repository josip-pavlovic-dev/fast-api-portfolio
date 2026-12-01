-- SQLite for Beginners - NULL: the missing value (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- MISTAKE EQNULL   (deliberate mistake: this one is wrong on purpose)
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email = NULL;

-- FIX ISNULL
SELECT customer_id, first_name, last_name, email
FROM customers
WHERE email IS NULL;

-- COUNT
SELECT COUNT(*)            AS all_rows,
       COUNT(email)        AS with_email,
       COUNT(loyalty_tier) AS with_tier
FROM customers;

-- COALESCE
SELECT first_name, last_name,
       COALESCE(loyalty_tier, 'None yet') AS tier,
       IFNULL(email, '(no email)')       AS email
FROM customers
WHERE loyalty_tier IS NULL OR email IS NULL;
