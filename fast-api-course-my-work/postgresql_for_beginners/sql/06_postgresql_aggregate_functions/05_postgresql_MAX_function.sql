-- Oblast 06, lekcija 05: PostgreSQL MAX()
-- Teorija: ../../06_postgresql_aggregate_functions/05_postgresql_MAX_function.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: izaberi pojedinačni blok ili označeni upit i koristi Run Selected Query.

-- @block Vežba 1: Globalni maksimum trajanja i minute
SELECT
    MAX(milliseconds) AS longest_milliseconds,
    pg_typeof(MAX(milliseconds)) AS maximum_type,
    MAX(milliseconds) / 60000 AS whole_minutes,
    MAX(milliseconds) / 60000.0 AS precise_minutes,
    ROUND(MAX(milliseconds) / 60000.0, 2) AS rounded_minutes
FROM public.tracks;

-- @block Vežba 2: Svi redovi koji dele globalni maksimum
SELECT
    track_id,
    name,
    album_id,
    milliseconds
FROM public.tracks
WHERE milliseconds = (
    SELECT MAX(milliseconds)
    FROM public.tracks
)
ORDER BY track_id;

-- @block Vežba 3: Izaberi jedan red uz stabilan tie-breaker
SELECT track_id, name, album_id, milliseconds
FROM public.tracks
ORDER BY milliseconds DESC, track_id ASC
LIMIT 1;

-- @block Vežba 4: Maksimalno trajanje po albumu
SELECT
    album_id,
    MAX(milliseconds) AS longest_milliseconds,
    ROUND(MAX(milliseconds) / 60000.0, 2) AS longest_minutes
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 10;

-- @block Vežba 5: Vrati sve numere koje dele maksimum svog albuma
WITH album_maxima AS (
    SELECT
        album_id,
        MAX(milliseconds) AS longest_milliseconds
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
JOIN album_maxima AS m
    ON m.album_id = t.album_id
   AND m.longest_milliseconds = t.milliseconds
WHERE t.album_id IS NOT NULL
ORDER BY t.album_id, t.track_id;

-- @block Vežba 6: Tipovi koje MAX() zadržava
SELECT
    pg_typeof((SELECT MAX(milliseconds) FROM public.tracks)) AS integer_max_type,
    pg_typeof((SELECT MAX(total) FROM public.invoices)) AS numeric_max_type,
    pg_typeof((SELECT MAX(invoice_date) FROM public.invoices)) AS timestamp_max_type,
    pg_typeof((SELECT MAX(name) FROM public.tracks)) AS text_max_type;

-- @block Vežba 7: Prazan skup i skup sa isključivo NULL vrednostima
SELECT
    'empty' AS input_case,
    COUNT(*) AS input_rows,
    MAX(value) AS maximum
FROM (
    SELECT NULL::numeric AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL',
    COUNT(*),
    MAX(value)
FROM (
    VALUES (NULL::numeric), (NULL::numeric)
) AS all_null(value);

-- @block Vežba 8: Eksplicitna zamena NULL maksimuma nulom
SELECT
    MAX(total) AS empty_maximum,
    COALESCE(MAX(total), 0::numeric) AS empty_maximum_as_zero
FROM public.invoices
WHERE FALSE;

-- @block Vežba 9: DISTINCT ne menja maksimum
WITH sample(value) AS (
    VALUES (1::integer), (1), (5), (NULL::integer)
)
SELECT
    MAX(value) AS maximum_all,
    MAX(DISTINCT value) AS maximum_distinct
FROM sample;

-- @block Vežba 10: Uslovni maksimum pomoću FILTER i CASE
SELECT
    MAX(total) AS largest_invoice,
    MAX(total) FILTER (
        WHERE billing_country = 'USA'
    ) AS largest_us_invoice,
    MAX(CASE
        WHEN billing_country = 'USA' THEN total
    END) AS us_invoice_with_case
FROM public.invoices;

-- @block Vežba 11: Tekstualni maksimum zavisi od kolacije
WITH sample(value) AS (
    VALUES ('a'::text), ('B'), (NULL::text)
)
SELECT
    MAX(value) AS database_collation_max,
    MAX(value COLLATE "C") AS c_collation_max,
    (
        SELECT datcollate
        FROM pg_database
        WHERE datname = current_database()
    ) AS database_collation,
    (
        SELECT datctype
        FROM pg_database
        WHERE datname = current_database()
    ) AS database_character_type
FROM sample;

-- @block Vežba 12: Tekstualni maksimum naspram numeričkog maksimuma
WITH sample(value) AS (
    VALUES ('100'::text), ('9'::text), ('10'::text)
)
SELECT
    MAX(value COLLATE "C") AS lexical_max,
    MAX(value::integer) AS numeric_max
FROM sample;

-- @block Vežba 13: Agregatni MAX() i skalarni GREATEST()
SELECT
    GREATEST(10, 20, 5) AS scalar_maximum,
    GREATEST(10, NULL::integer, 5) AS scalar_maximum_with_null,
    GREATEST(NULL::integer, NULL::integer) AS all_null_greatest,
    (
        SELECT MAX(value)
        FROM (VALUES (10), (NULL::integer), (5)) AS sample(value)
    ) AS aggregate_maximum;

-- SQLite max(10, NULL, 5) vraća NULL; PostgreSQL GREATEST ignoriše pojedinačni NULL.
