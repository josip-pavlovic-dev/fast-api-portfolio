-- Oblast 06, lekcija 07: PostgreSQL STRING_AGG()
-- Teorija: ../../06_postgresql_aggregate_functions/07_postgresql_STRING_AGG_function.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: izaberi pojedinačni blok ili označeni upit i koristi Run Selected Query.

-- @block Vežba 1: Uređena lista numera za album 10
SELECT
    album_id,
    COUNT(*) AS track_count,
    STRING_AGG(name, ', ' ORDER BY track_id) AS track_names
FROM public.tracks
WHERE album_id = 10
GROUP BY album_id;

-- @block Vežba 2: Liste numera po albumu, sa nezavisnim redosledima grupa i stavki
SELECT
    album_id,
    COUNT(*) AS track_count,
    STRING_AGG(name, ' | ' ORDER BY name, track_id) AS track_names
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 10;

-- @block Vežba 3: Uslovna konkatenacija sa FILTER i CASE
SELECT
    album_id,
    STRING_AGG(name, ', ' ORDER BY track_id) AS all_tracks,
    STRING_AGG(name, ', ' ORDER BY track_id)
        FILTER (WHERE name LIKE 'S%') AS s_tracks,
    STRING_AGG(
        CASE WHEN name LIKE 'S%' THEN name END,
        ', ' ORDER BY track_id
    ) AS s_tracks_with_case
FROM public.tracks
WHERE album_id = 10
GROUP BY album_id;

-- @block Vežba 4: Prazan i NULL tekst, uz oba oblika separatora
WITH sample(position, value) AS (
    VALUES
        (1, 'a'::text),
        (2, NULL::text),
        (3, ''::text),
        (4, 'b'::text)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_values,
    STRING_AGG(value, '|' ORDER BY position) AS concatenated,
    STRING_AGG(value, NULL::text ORDER BY position) AS no_separator
FROM sample;

-- Očekivano: 4 | 3 | a||b | ab. NULL se preskače, a prazan string se zadržava.

-- @block Vežba 5: Prazan ulaz i redovi sa samo NULL vrednostima
SELECT
    'empty' AS input_case,
    COUNT(*) AS input_rows,
    STRING_AGG(value, '|') AS concatenated
FROM (
    SELECT NULL::text AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL',
    COUNT(*),
    STRING_AGG(value, '|')
FROM (
    VALUES (NULL::text), (NULL::text)
) AS all_null(value);

-- @block Vežba 6: NULL rezultat eksplicitno prikaži kao praznu listu
SELECT
    STRING_AGG(name, ', ' ORDER BY track_id) AS empty_aggregate,
    COALESCE(STRING_AGG(name, ', ' ORDER BY track_id), '') AS empty_list
FROM public.tracks
WHERE album_id = -1;

-- @block Vežba 7: DISTINCT i prilagođeni separator
WITH sample(value) AS (
    VALUES ('rock'::text), ('jazz'), ('rock'), (NULL::text)
)
SELECT
    STRING_AGG(value, ' | ' ORDER BY value) AS all_values,
    STRING_AGG(DISTINCT value, ' | ' ORDER BY value) AS unique_values
FROM sample;

-- @block Vežba 8: Jedinstvene vrednosti poređane po prvom pojavljivanju
WITH sample(value, position) AS (
    VALUES
        ('rock'::text, 3),
        ('jazz', 2),
        ('rock', 1)
),
unique_values AS (
    SELECT
        value,
        MIN(position) AS first_position
    FROM sample
    GROUP BY value
)
SELECT STRING_AGG(value, ' | ' ORDER BY first_position) AS first_seen_order
FROM unique_values;

-- @block Vežba 9: Eksplicitno kastuj numeričke vrednosti u tekst
SELECT
    album_id,
    STRING_AGG(track_id::text, ', ' ORDER BY track_id) AS track_ids
FROM public.tracks
WHERE album_id = 10
GROUP BY album_id;

-- @block Vežba 10: Tip rezultata tekstualne konkatenacije
SELECT
    STRING_AGG(name, ', ' ORDER BY track_id) AS track_names,
    pg_typeof(STRING_AGG(name, ', ' ORDER BY track_id)) AS result_type
FROM public.tracks
WHERE album_id = 10;

-- @block Vežba 11: Lista stavki računa po računu
SELECT
    ii.invoice_id,
    COUNT(*) AS invoice_item_rows,
    STRING_AGG(t.name, ', ' ORDER BY ii.invoice_line_id) AS purchased_tracks
FROM public.invoice_items AS ii
JOIN public.tracks AS t
    ON t.track_id = ii.track_id
GROUP BY ii.invoice_id
ORDER BY ii.invoice_id
LIMIT 5;
