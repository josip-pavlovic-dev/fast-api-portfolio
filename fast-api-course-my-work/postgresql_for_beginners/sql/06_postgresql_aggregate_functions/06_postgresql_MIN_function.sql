-- Oblast 06, lekcija 06: PostgreSQL MIN()
-- Teorija: ../../06_postgresql_aggregate_functions/06_postgresql_MIN_function.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: izaberi pojedinačni blok ili označeni upit i koristi Run Selected Query.

-- @block Vežba 1: Globalni minimum trajanja i minute
SELECT
    MIN(milliseconds) AS shortest_milliseconds,
    pg_typeof(MIN(milliseconds)) AS minimum_type,
    MIN(milliseconds) / 60000 AS whole_minutes,
    MIN(milliseconds) / 60000.0 AS precise_minutes,
    ROUND(MIN(milliseconds) / 60000.0, 4) AS rounded_minutes
FROM public.tracks;

-- @block Vežba 2: Svi redovi koji dele globalni minimum
SELECT
    track_id,
    name,
    album_id,
    milliseconds
FROM public.tracks
WHERE milliseconds = (
    SELECT MIN(milliseconds)
    FROM public.tracks
)
ORDER BY track_id;

-- @block Vežba 3: Izaberi jedan red uz stabilan tie-breaker
SELECT track_id, name, album_id, milliseconds
FROM public.tracks
ORDER BY milliseconds ASC, track_id ASC
LIMIT 1;

-- @block Vežba 4: Minimalno trajanje po albumu
SELECT
    album_id,
    COUNT(*) AS track_count,
    MIN(milliseconds) AS shortest_milliseconds,
    ROUND(MIN(milliseconds) / 60000.0, 3) AS shortest_minutes
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 10;

-- @block Vežba 5: Vrati sve numere koje dele minimum svog albuma
WITH album_minima AS (
    SELECT
        album_id,
        MIN(milliseconds) AS shortest_milliseconds
    FROM public.tracks
    WHERE album_id IS NOT NULL
    GROUP BY album_id
)
SELECT
    t.album_id,
    t.track_id,
    t.name,
    t.milliseconds
FROM public.tracks AS t
JOIN album_minima AS m
    ON m.album_id = t.album_id
   AND m.shortest_milliseconds = t.milliseconds
WHERE t.album_id IS NOT NULL
ORDER BY t.album_id, t.track_id;

-- @block Vežba 6: Tipovi koje MIN() zadržava
SELECT
    pg_typeof((SELECT MIN(milliseconds) FROM public.tracks)) AS integer_min_type,
    pg_typeof((SELECT MIN(total) FROM public.invoices)) AS numeric_min_type,
    pg_typeof((SELECT MIN(invoice_date) FROM public.invoices)) AS timestamp_min_type,
    pg_typeof((SELECT MIN(name) FROM public.tracks)) AS text_min_type;

-- @block Vežba 7: Prazan skup i skup sa isključivo NULL vrednostima
SELECT
    'empty' AS input_case,
    COUNT(*) AS input_rows,
    MIN(value) AS minimum
FROM (
    SELECT NULL::numeric AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL',
    COUNT(*),
    MIN(value)
FROM (
    VALUES (NULL::numeric), (NULL::numeric)
) AS all_null(value);

-- @block Vežba 8: Eksplicitna zamena NULL minimuma nulom
SELECT
    MIN(total) AS empty_minimum,
    COALESCE(MIN(total), 0::numeric) AS empty_minimum_as_zero
FROM public.invoices
WHERE FALSE;

-- @block Vežba 9: DISTINCT ne menja minimum
WITH sample(value) AS (
    VALUES (5::integer), (1), (1), (NULL::integer)
)
SELECT
    MIN(value) AS minimum_all,
    MIN(DISTINCT value) AS minimum_distinct
FROM sample;

-- @block Vežba 10: Uslovni minimum pomoću FILTER i CASE
SELECT
    MIN(total) AS smallest_invoice,
    MIN(total) FILTER (
        WHERE billing_country = 'USA'
    ) AS smallest_us_invoice,
    MIN(CASE
        WHEN billing_country = 'USA' THEN total
    END) AS us_invoice_with_case
FROM public.invoices;

-- @block Vežba 11: Tekstualni minimum zavisi od kolacije
WITH sample(value) AS (
    VALUES ('a'::text), ('B'), (NULL::text)
)
SELECT
    MIN(value) AS database_collation_min,
    MIN(value COLLATE "C") AS c_collation_min,
    (
        SELECT datcollate
        FROM pg_database
        WHERE datname = current_database()
    ) AS database_collation
FROM sample;

-- @block Vežba 12: Tekstualni minimum naspram numeričkog minimuma
WITH sample(value) AS (
    VALUES ('100'::text), ('9'::text), ('10'::text)
)
SELECT
    MIN(value COLLATE "C") AS lexical_min,
    MIN(value::integer) AS numeric_min
FROM sample;

-- @block Vežba 13: Najraniji datum i minimum iznosa računa
SELECT
    MIN(invoice_date) AS earliest_invoice,
    MIN(total) AS smallest_invoice,
    pg_typeof(MIN(invoice_date)) AS invoice_date_type,
    pg_typeof(MIN(total)) AS total_type
FROM public.invoices;

-- @block Vežba 14: Agregatni MIN() i skalarni LEAST()
SELECT
    LEAST(10, 20, 5) AS scalar_minimum,
    LEAST(10, NULL::integer, 5) AS scalar_minimum_with_null,
    LEAST(NULL::integer, NULL::integer) AS all_null_least,
    (
        SELECT MIN(value)
        FROM (VALUES (10), (NULL::integer), (5)) AS sample(value)
    ) AS aggregate_minimum;

-- SQLite min(10, NULL, 5) vraća NULL; PostgreSQL LEAST ignoriše pojedinačni NULL.
