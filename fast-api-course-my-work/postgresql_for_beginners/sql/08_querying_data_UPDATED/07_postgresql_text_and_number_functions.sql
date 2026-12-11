-- Oblast 08, lekcija 07: tekstualne i numeričke funkcije
-- Teorija: ../../08_querying_data_UPDATED/07_postgresql_text_and_number_functions.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi ciljnu bazu i port
SELECT current_database() AS database, current_setting('port') AS port;

-- @block Spoj puno ime i prikaži email domen
SELECT
    customer_id,
    first_name,
    last_name,
    first_name || ' ' || last_name AS full_name,
    email,
    CASE
        WHEN strpos(email, '@') > 0
        THEN substring(email FROM strpos(email, '@') + 1)
        ELSE NULL
    END AS email_domain
FROM public.customers
ORDER BY customer_id
LIMIT 10;
-- U početnoj kopiji: 473 nenull email vrednosti sadrže @; 27 email vrednosti je NULL.

-- @block || propagira NULL, dok concat funkcije preskaču NULL argumente
SELECT
    'Ana'::text || ' ' || NULL::text AS operator_result,
    concat('Ana', NULL::text) AS concat_result,
    concat_ws(' ', 'Ana', NULL::text) AS concat_ws_result;

-- @block Velika i mala slova i dužina u UTF-8 tekstu
SELECT
    upper('čaj') AS uppercase_text,
    lower('ČAJ') AS lowercase_text,
    length('čaj') AS characters,
    octet_length('čaj') AS utf8_bytes,
    char_length(U&'e\0301') AS combining_sequence_code_points,
    octet_length(U&'e\0301') AS combining_sequence_bytes;

-- @block Pozitivne pozicije i PostgreSQL sintakse za podstring
SELECT
    strpos('ana@example.test', '@') AS strpos_at,
    position('@' IN 'ana@example.test') AS position_at,
    substring('Brightwater' FROM 1 FOR 6) AS first_six,
    substr('Brightwater', 7) AS remaining_text;

-- @block Zaštiti izdvajanje domena kada separator nedostaje
WITH email_examples(email) AS (
    VALUES ('ana@example.test'), ('nema-at'), ('ime@'), (NULL::text)
)
SELECT
    email,
    strpos(email, '@') AS at_position,
    CASE
        WHEN strpos(email, '@') > 0
        THEN substring(email FROM strpos(email, '@') + 1)
        ELSE NULL
    END AS email_domain
FROM email_examples;

-- @block Negativna početna pozicija nije prenosiva iz SQLite-a
SELECT
    substring('Brightwater' FROM -2 FOR 4) AS postgresql_negative_start;
-- PostgreSQL vraća B; SQLite substr('Brightwater', -2, 4) vraća er.

-- @block Ukloni očekivane telefonske prikazne znakove samo u rezultatu
SELECT
    customer_id,
    phone,
    replace(
        replace(
            replace(
                replace(phone, '(', ''),
                ')', ''
            ),
            ' ', ''
        ),
        '-', ''
    ) AS digits
FROM public.customers
WHERE phone IS NOT NULL
ORDER BY customer_id
LIMIT 12;
-- U početnoj kopiji 401 nenull telefon posle zamena ima 10 cifara; to nije validacija.

-- @block TRIM i BTRIM uklanjaju znakove samo na krajevima
SELECT
    trim('  SQL  Lite  ') AS trim_spaces,
    btrim('xxBrightwaterxxx', 'x') AS trim_character_set,
    trim(BOTH '.' FROM '...report...') AS trim_periods;

-- @block Poredi celobrojno deljenje, NUMERIC cast i TRUNC
SELECT
    16 / 39 AS integer_division,
    -7 / 2 AS negative_integer_division,
    16::numeric / 39::numeric AS decimal_division,
    16.88::numeric::integer AS numeric_cast_rounds,
    trunc(16.88::numeric) AS numeric_truncates,
    (-7.9)::numeric::integer AS negative_numeric_cast,
    trunc((-7.9)::numeric) AS negative_truncation;

-- @block NUMERIC ROUND, negativna skala i ABS
SELECT
    round(1.235::numeric, 2) AS positive_half,
    round((-1.235)::numeric, 2) AS negative_half,
    round(2.5::numeric) AS positive_integer_half,
    round((-2.5)::numeric) AS negative_integer_half,
    round(1234.5::numeric, -2) AS nearest_hundred,
    abs((-12.50)::numeric) AS absolute_value;

-- @block Izračunaj odnos i procenat pre konačnog zaokruživanja
SELECT
    product_id,
    product_name,
    unit_price,
    unit_cost,
    round(unit_cost / nullif(unit_price, 0), 2) AS cost_ratio,
    round(
        100.00 * unit_cost / nullif(unit_price, 0),
        2
    ) AS cost_percent
FROM public.products
ORDER BY product_id
LIMIT 8;
-- Za prvi proizvod: odnos 0.42, procenat 42.21.

-- @block NULLIF pretvara nulti delilac u NULL umesto greške
SELECT
    10::numeric / nullif(0::numeric, 0::numeric) AS safe_division;
