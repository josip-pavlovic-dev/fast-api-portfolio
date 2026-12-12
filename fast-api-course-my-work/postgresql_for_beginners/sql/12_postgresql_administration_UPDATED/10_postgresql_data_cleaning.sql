-- Oblast 12, lekcija 10: čišćenje i normalizacija CSV podataka.
-- Pokreni kroz CLI fajl 21_postgresql_data_cleaning.txt ili u istoj sesiji
-- nakon što postoje TEMP tabele lesson_12_10_raw_signups i
-- lesson_12_10_brightwater_customer_emails.
-- Svaki @block je jedna SQL naredba; TEMP objekti se uklanjaju rollback-om.

-- @block profile_raw_signups
SELECT
    count(*) AS raw_rows,
    count(*) FILTER (
        WHERE NULLIF(btrim(first_name), '') IS NULL
    ) AS first_name_blank,
    count(*) FILTER (
        WHERE NULLIF(btrim(last_name), '') IS NULL
    ) AS last_name_blank,
    count(*) FILTER (
        WHERE NULLIF(btrim(email), '') IS NULL
    ) AS email_blank,
    count(*) FILTER (
        WHERE NULLIF(btrim(phone), '') IS NULL
    ) AS phone_blank,
    count(*) FILTER (
        WHERE NULLIF(btrim(state), '') IS NULL
    ) AS state_blank,
    count(*) FILTER (
        WHERE NULLIF(btrim(signed_up_on), '') IS NULL
    ) AS signed_up_on_blank
FROM lesson_12_10_raw_signups;

-- @block preview_raw_signups
SELECT
    source_row_number,
    first_name,
    last_name,
    email,
    phone,
    state,
    signed_up_on
FROM lesson_12_10_raw_signups
ORDER BY source_row_number
LIMIT 10;

-- @block create_cleaned_signups
CREATE TEMP TABLE lesson_12_10_cleaned_signups
ON COMMIT DROP AS
WITH raw_values AS (
    SELECT
        source_row_number,
        first_name AS first_name_raw,
        last_name AS last_name_raw,
        email AS email_raw,
        phone AS phone_raw,
        state AS state_raw,
        signed_up_on AS signed_up_on_raw,
        NULLIF(btrim(first_name), '') AS first_name_trimmed,
        NULLIF(btrim(last_name), '') AS last_name_trimmed,
        lower(NULLIF(btrim(email), '')) AS email_clean,
        upper(NULLIF(btrim(state), '')) AS state_clean,
        NULLIF(btrim(signed_up_on), '') AS signed_up_on_trimmed,
        regexp_replace(COALESCE(phone, ''), '[^0-9]', '', 'g') AS phone_digits
    FROM lesson_12_10_raw_signups
),
phone_values AS (
    SELECT
        raw_values.*,
        CASE
            WHEN length(phone_digits) = 11
             AND left(phone_digits, 1) = '1'
            THEN substring(phone_digits FROM 2)
            ELSE phone_digits
        END AS phone_cleaned
    FROM raw_values
),
normalized_values AS (
    SELECT
        phone_values.*,
        initcap(first_name_trimmed) AS first_name_clean,
        initcap(last_name_trimmed) AS last_name_clean,
        CASE
            WHEN email_clean IS NULL THEN 'MISSING'
            WHEN email_clean ~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'
                THEN 'VALID'
            ELSE 'REVIEW'
        END AS email_status,
        CASE
            WHEN NULLIF(btrim(phone_raw), '') IS NULL THEN 'MISSING'
            WHEN phone_raw ~ '[^0-9+(). -]' THEN 'REVIEW'
            WHEN phone_cleaned ~ '^[0-9]{10}$' THEN 'VALID'
            ELSE 'REVIEW'
        END AS phone_status,
        CASE
            WHEN state_clean IS NULL THEN 'MISSING'
            WHEN state_clean ~ '^[A-Z]{2}$' THEN 'VALID'
            ELSE 'REVIEW'
        END AS state_status,
        CASE
            WHEN signed_up_on_trimmed IS NULL THEN 'MISSING'
            WHEN signed_up_on_trimmed ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
             AND pg_input_is_valid(signed_up_on_trimmed, 'date')
                THEN 'VALID'
            ELSE 'REVIEW'
        END AS date_status,
        CASE
            WHEN signed_up_on_trimmed ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
             AND pg_input_is_valid(signed_up_on_trimmed, 'date')
            THEN signed_up_on_trimmed::date
            ELSE NULL
        END AS signed_up_on_date
    FROM phone_values
),
ranked_values AS (
    SELECT
        normalized_values.*,
        CASE
            WHEN email_clean IS NULL THEN 1::bigint
            ELSE row_number() OVER (
                PARTITION BY email_clean
                ORDER BY source_row_number
            )
        END AS duplicate_rank
    FROM normalized_values
)
SELECT
    ranked_values.*,
    (existing.email IS NOT NULL) AS existing_customer,
    CASE
        WHEN email_status <> 'VALID' THEN 'INVALID_EMAIL'
        WHEN first_name_clean IS NULL OR last_name_clean IS NULL
            THEN 'NAME_REVIEW'
        WHEN duplicate_rank > 1 THEN 'DUPLICATE_IN_FILE'
        WHEN existing.email IS NOT NULL THEN 'EXISTING_CUSTOMER'
        WHEN phone_status <> 'VALID' THEN 'PHONE_REVIEW'
        WHEN state_status <> 'VALID' THEN 'STATE_REVIEW'
        WHEN date_status <> 'VALID' THEN 'DATE_REVIEW'
        ELSE 'READY'
    END AS load_status
FROM ranked_values
LEFT JOIN lesson_12_10_brightwater_customer_emails AS existing
    ON existing.email = ranked_values.email_clean;

-- @block show_duplicate_groups
SELECT
    email_clean,
    count(*) AS rows_in_file,
    count(*) FILTER (WHERE duplicate_rank > 1) AS rows_marked_duplicate
FROM lesson_12_10_cleaned_signups
WHERE email_clean IS NOT NULL
GROUP BY email_clean
HAVING count(*) > 1
ORDER BY email_clean;

-- @block show_email_review
SELECT
    source_row_number,
    email_raw,
    email_clean,
    email_status,
    load_status
FROM lesson_12_10_cleaned_signups
WHERE email_status <> 'VALID'
ORDER BY source_row_number;

-- @block show_phone_review
SELECT
    source_row_number,
    phone_raw,
    phone_digits,
    phone_cleaned,
    phone_status,
    load_status
FROM lesson_12_10_cleaned_signups
WHERE phone_status <> 'VALID'
ORDER BY source_row_number;

-- @block show_state_review
SELECT
    source_row_number,
    state_raw,
    state_clean,
    state_status
FROM lesson_12_10_cleaned_signups
WHERE state_status <> 'VALID'
ORDER BY source_row_number;

-- @block create_load_preview
CREATE TEMP TABLE lesson_12_10_load_preview
ON COMMIT DROP AS
SELECT
    source_row_number,
    first_name_clean AS first_name,
    last_name_clean AS last_name,
    email_clean AS email,
    phone_cleaned AS phone,
    state_clean AS state,
    signed_up_on_date AS signed_up_on
FROM lesson_12_10_cleaned_signups
WHERE load_status = 'READY';

-- @block show_load_status_counts
SELECT
    load_status,
    count(*) AS row_count
FROM lesson_12_10_cleaned_signups
GROUP BY load_status
ORDER BY load_status;

-- @block show_ready_rows
SELECT
    source_row_number,
    first_name,
    last_name,
    email,
    phone,
    state,
    signed_up_on
FROM lesson_12_10_load_preview
ORDER BY source_row_number;

-- @block verify_result_counts
SELECT
    count(*) AS raw_rows,
    count(*) FILTER (
        WHERE email_clean IS NOT NULL AND duplicate_rank = 1
    ) AS first_email_occurrences,
    count(*) FILTER (WHERE duplicate_rank > 1) AS duplicate_rows,
    count(*) FILTER (WHERE load_status = 'INVALID_EMAIL') AS invalid_email_rows,
    count(*) FILTER (WHERE load_status = 'EXISTING_CUSTOMER') AS existing_customer_rows,
    count(*) FILTER (WHERE load_status = 'PHONE_REVIEW') AS phone_review_rows,
    count(*) FILTER (WHERE load_status = 'READY') AS ready_rows,
    (SELECT count(*) FROM lesson_12_10_load_preview) AS load_preview_rows
FROM lesson_12_10_cleaned_signups;
