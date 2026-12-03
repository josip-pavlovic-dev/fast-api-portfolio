-- Oblast 12, lekcija 10: Data cleaning
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.md
-- CLI:
-- ../../../playground/cli/21_data_cleaning.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.py
--
-- Pokreni nad read-only Brightwater main bazom:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/07_course_updates_intro/SQLite_course_lesson_files/brightwater.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/10_data_cleaning.sql
--
-- Skripta koristi TEMP staging tabelu i ne pravi INSERT u main.customers.

.bail on
.headers on
.mode column

CREATE TEMP TABLE customer_staging (
    first_name TEXT,
    last_name TEXT,
    email TEXT,
    phone TEXT,
    state TEXT,
    signed_up_on TEXT
);

ALTER TABLE customer_staging ADD COLUMN phone_cleaned TEXT;
ALTER TABLE customer_staging ADD COLUMN phone_status TEXT;
ALTER TABLE customer_staging ADD COLUMN email_status TEXT;
ALTER TABLE customer_staging ADD COLUMN date_status TEXT;
ALTER TABLE customer_staging ADD COLUMN load_status TEXT;

INSERT INTO customer_staging (
    first_name, last_name, email, phone, state, signed_up_on
) VALUES
    ('john', 'smith', 'john.smith@example.com', '(512) 555-0141', 'tx', '2026-11-01'),
    ('AMELIA', 'Brown', 'AMELIA.BROWN@EXAMPLE.COM', '+1-555.123.4567', 'TX ', '2026-11-02'),
    ('  Priya', 'Patel ', 'priya.patel@example.com', '555 987 6543', 'Co', '2026-11-03'),
    ('carlos', 'garcia', 'carlos.garcia@example.com', '5559876543x', 'GA', '2026-11-04'),
    ('Mei', 'LEE', 'MEI.LEE@EXAMPLE.COM', '+1 (303) 555-0199', 'ga', '2026-11-05'),
    ('zoe ', 'wright', 'zoe.wright@example.com', '404.555.0123', 'ma', '2026-11-06'),
    ('Omar', 'Hassan', 'omar.hassan@example.com', '555-0100', 'IL', '2026-11-07'),
    ('hannah', 'walker', 'hannah.walker.example.com', '(617)555-0177', 'or', '2026-11-08'),
    ('Liam', 'O''Neil', 'liam.oneil@example.com', '+15125550142', 'Tx', '2026-11-09'),
    ('ava', 'young', 'ava.young@example.com', '312 555 0188', 'co', '2026-11-01'),
    ('Priya ', 'patel', 'priya.patel@example.com', '555 987 6543', 'CO', '2026-11-03'),
    ('john', 'Smith', 'John.Smith@example.com ', '(512) 555-0141', 'TX', '2026-11-01'),
    ('Carlos', 'Garcia', 'carlos.garcia@example.com', '555-0100', 'GA', '2026-11-04'),
    ('leo', 'adams', 'leo.adams3@example.com', '543-272-4888', 'CO', '2026-11-05');

.print '1. Profil staging reda'
SELECT
    COUNT(*) AS staging_rows,
    SUM(CASE WHEN trim(COALESCE(first_name, '')) = '' THEN 1 ELSE 0 END) AS first_name_blank,
    SUM(CASE WHEN trim(COALESCE(last_name, '')) = '' THEN 1 ELSE 0 END) AS last_name_blank,
    SUM(CASE WHEN trim(COALESCE(email, '')) = '' THEN 1 ELSE 0 END) AS email_blank,
    SUM(CASE WHEN trim(COALESCE(phone, '')) = '' THEN 1 ELSE 0 END) AS phone_blank,
    SUM(CASE WHEN trim(COALESCE(state, '')) = '' THEN 1 ELSE 0 END) AS state_blank,
    SUM(CASE WHEN trim(COALESCE(signed_up_on, '')) = '' THEN 1 ELSE 0 END) AS signed_up_on_blank
FROM customer_staging;

UPDATE customer_staging
SET
    first_name = upper(substr(trim(first_name), 1, 1))
                 || lower(substr(trim(first_name), 2)),
    last_name = CASE
        WHEN instr(trim(last_name), '''') > 0 THEN
            upper(substr(trim(last_name), 1, 1))
            || lower(substr(trim(last_name), 2,
                        instr(trim(last_name), '''') - 2))
            || substr(trim(last_name), instr(trim(last_name), ''''), 1)
            || upper(substr(trim(last_name),
                           instr(trim(last_name), '''') + 1, 1))
            || lower(substr(trim(last_name),
                           instr(trim(last_name), '''') + 2))
        ELSE
            upper(substr(trim(last_name), 1, 1))
            || lower(substr(trim(last_name), 2))
    END,
    email = lower(trim(email)),
    state = upper(trim(state)),
    signed_up_on = trim(signed_up_on);

UPDATE customer_staging
SET phone_cleaned = replace(
    replace(
        replace(
            replace(
                replace(
                    replace(COALESCE(phone, ''), '(', ''),
                    ')', ''
                ),
                '-', ''
            ),
            '.', ''
        ),
        ' ', ''
    ),
    '+', ''
);

UPDATE customer_staging
SET phone_cleaned = CASE
    WHEN length(phone_cleaned) = 11
     AND substr(phone_cleaned, 1, 1) = '1'
    THEN substr(phone_cleaned, 2)
    ELSE phone_cleaned
END;

UPDATE customer_staging
SET phone_status = CASE
    WHEN length(phone_cleaned) = 10
     AND phone_cleaned NOT GLOB '*[^0-9]*'
    THEN 'VALID'
    ELSE 'REVIEW'
END;

UPDATE customer_staging
SET email_status = CASE
    WHEN instr(email, '@') > 1
     AND instr(substr(email, instr(email, '@') + 1), '.') > 1
     AND substr(email, -1) <> '.'
    THEN 'VALID'
    ELSE 'REVIEW'
END;

UPDATE customer_staging
SET date_status = CASE
    WHEN signed_up_on IS NOT NULL
     AND trim(signed_up_on) <> ''
     AND date(trim(signed_up_on)) = trim(signed_up_on)
    THEN 'VALID'
    ELSE 'REVIEW'
END;

.print '2. Normalizovani staging redovi'
SELECT rowid, first_name, last_name, email, phone_cleaned, phone_status,
       state, signed_up_on, date_status, email_status
FROM customer_staging
ORDER BY rowid;

.print '3. Email duplikati pre deduplikacije'
SELECT email, COUNT(*) AS duplicate_count
FROM customer_staging
GROUP BY email
HAVING COUNT(*) > 1
ORDER BY email;

WITH ranked AS (
    SELECT
        rowid AS staging_row_id,
        row_number() OVER (
            PARTITION BY email
            ORDER BY rowid
        ) AS duplicate_rank
    FROM customer_staging
)
DELETE FROM customer_staging
WHERE rowid IN (
    SELECT staging_row_id
    FROM ranked
    WHERE duplicate_rank > 1
);

SELECT COUNT(*) AS rows_after_dedupe
FROM customer_staging;

.print '4. Neispravni emailovi'
SELECT rowid, email
FROM customer_staging
WHERE email_status <> 'VALID';

.print '5. Brightwater customers koji vec postoje'
SELECT
    s.rowid,
    s.email,
    c.customer_id
FROM customer_staging AS s
JOIN main.customers AS c
  ON lower(trim(c.email)) = s.email
ORDER BY s.rowid;

UPDATE customer_staging
SET load_status = CASE
    WHEN email_status <> 'VALID' THEN 'INVALID_EMAIL'
    WHEN EXISTS (
        SELECT 1
        FROM main.customers AS c
        WHERE lower(trim(c.email)) = customer_staging.email
    ) THEN 'EXISTING_CUSTOMER'
    WHEN phone_status <> 'VALID' THEN 'PHONE_REVIEW'
    WHEN date_status <> 'VALID' THEN 'DATE_REVIEW'
    ELSE 'READY'
END;

.print '6. Finalni statusi'
SELECT load_status, COUNT(*) AS rows
FROM customer_staging
GROUP BY load_status
ORDER BY load_status;

.print '7. Staging redovi spremni za insert'
SELECT
    first_name,
    last_name,
    email,
    phone_cleaned,
    state,
    signed_up_on
FROM customer_staging
WHERE load_status = 'READY'
ORDER BY rowid;
