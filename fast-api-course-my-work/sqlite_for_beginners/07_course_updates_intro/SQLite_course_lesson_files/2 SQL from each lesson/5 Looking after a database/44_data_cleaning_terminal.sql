-- SQLite for Beginners - Data cleaning (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
-- Setup used in the video: .mode table
.import --csv new_signups.csv customers_staging
SELECT COUNT(*) FROM customers_staging;
SELECT COUNT(*) AS rows, COUNT(NULLIF(email, '')) AS emails,
       COUNT(NULLIF(phone, '')) AS phones FROM customers_staging;
SELECT '[' || first_name || ']' AS first_name, last_name, email, phone, state
FROM customers_staging LIMIT 6;
BEGIN;
UPDATE customers_staging SET first_name = TRIM(first_name),
       last_name = TRIM(last_name), email = LOWER(TRIM(email));
UPDATE customers_staging
SET first_name = UPPER(SUBSTR(first_name, 1, 1)) || LOWER(SUBSTR(first_name, 2)),
    last_name  = UPPER(SUBSTR(last_name, 1, 1))  || LOWER(SUBSTR(last_name, 2));
SELECT first_name, last_name, email FROM customers_staging LIMIT 6;
UPDATE customers_staging SET phone = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(phone, '(', ''), ')', ''), ' ', ''), '-', ''), '.', ''), '+', '');
UPDATE customers_staging SET phone = SUBSTR(phone, 2)
WHERE LENGTH(phone) = 11 AND phone LIKE '1%';
SELECT first_name, last_name, phone, 'CHECK' AS flag FROM customers_staging
WHERE LENGTH(phone) <> 10 OR phone GLOB '*[^0-9]*';
SELECT email, COUNT(*) FROM customers_staging
GROUP BY email HAVING COUNT(*) > 1;
SAVEPOINT before_dedupe;
DELETE FROM customers_staging WHERE email IN (SELECT email FROM customers_staging GROUP BY email HAVING COUNT(*) > 1);
SELECT COUNT(*) FROM customers_staging;
ROLLBACK TO before_dedupe;
WITH r AS (SELECT rowid AS rid,
             ROW_NUMBER() OVER (PARTITION BY email ORDER BY rowid) AS rn
           FROM customers_staging)
DELETE FROM customers_staging WHERE rowid IN (SELECT rid FROM r WHERE rn > 1);
SELECT COUNT(*) FROM customers_staging;
SELECT s.first_name, s.last_name, s.email FROM customers_staging s
WHERE EXISTS (SELECT 1 FROM customers c WHERE LOWER(c.email) = s.email);
INSERT INTO customers (first_name, last_name, email, phone, state, joined_on)
SELECT first_name, last_name, email, phone, UPPER(TRIM(state)), signed_up_on
FROM customers_staging s
WHERE NOT EXISTS (SELECT 1 FROM customers c WHERE LOWER(c.email) = s.email);
SELECT changes() AS inserted;
COMMIT;
