-- Oblast 06, lekcija 03: PostgreSQL COUNT()
-- Teorija: ../../06_postgresql_aggregate_functions/03_postgresql_COUNT_function.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: pokreni pojedinačni blok ili označeni upit sa Run Selected Query.

-- @block Vežba 1: Broj redova, popunjenih kolona, različitih država i tip rezultata
SELECT
    COUNT(*) AS customer_rows,
    COUNT(company) AS non_null_companies,
    COUNT(DISTINCT country) AS distinct_countries,
    pg_typeof(COUNT(*)) AS count_type
FROM public.customers;

-- @block Vežba 2: Broj računa i različitih iznosa
SELECT
    COUNT(*) AS invoice_rows,
    COUNT(total) AS totals_present,
    COUNT(DISTINCT total) AS distinct_totals
FROM public.invoices;

-- @block Vežba 3: COUNT(*) i COUNT(1) broje iste redove
SELECT
    COUNT(*) AS all_customer_rows,
    COUNT(1) AS non_null_constant_values
FROM public.customers;

-- @block Vežba 4: NULL, nula i ponovljene numeričke vrednosti
WITH sample(value) AS (
    VALUES (NULL::integer), (NULL::integer), (0), (0), (1)
)
SELECT
    COUNT(*) AS row_count,
    COUNT(value) AS non_null_count,
    COUNT(DISTINCT value) AS distinct_non_null_count,
    COUNT(*) - COUNT(value) AS null_count
FROM sample;

-- @block Vežba 5: Prazan tekst je vrednost, a ne NULL
WITH sample(value) AS (
    VALUES (NULL::text), (''), ('x'), ('x')
)
SELECT
    COUNT(*) AS row_count,
    COUNT(value) AS non_null_count,
    COUNT(DISTINCT value) AS distinct_non_null_count
FROM sample;

-- @block Vežba 6: Broj numera po albumu
SELECT
    album_id,
    COUNT(*) AS track_rows,
    COUNT(track_id) AS track_ids
FROM public.tracks
GROUP BY album_id
ORDER BY track_rows DESC, album_id
LIMIT 10;

-- @block Vežba 7: Uslovno brojanje sa FILTER i CASE
SELECT
    COUNT(*) AS all_invoice_rows,
    COUNT(*) FILTER (WHERE total >= 10) AS invoices_at_least_10,
    COUNT(CASE WHEN total >= 10 THEN 1 END) AS case_count,
    COUNT(CASE WHEN total >= 10 THEN 1 ELSE 0 END) AS count_with_else_zero
FROM public.invoices;

-- @block Vežba 8: Prazan ulaz i redovi čije su vrednosti sve NULL
SELECT
    'empty input' AS input_case,
    COUNT(*) AS row_count,
    COUNT(value) AS non_null_count
FROM (
    SELECT NULL::integer AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL values',
    COUNT(*),
    COUNT(value)
FROM (
    VALUES (NULL::integer), (NULL::integer)
) AS all_null(value);

-- @block Vežba 9: Brojanje različitih kombinacija više kolona
SELECT COUNT(*) AS distinct_country_city_pairs
FROM (
    SELECT DISTINCT billing_country, billing_city
    FROM public.invoices
) AS country_city_pairs;

-- @block Vežba 10: COUNT(*) i broj poklopljenih albuma posle LEFT JOIN-a
SELECT
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS matched_albums,
    COUNT(DISTINCT ar.artist_id) AS distinct_artists,
    COUNT(*) FILTER (WHERE al.album_id IS NULL) AS artists_without_albums
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id;

-- @block Vežba 11: Izvođači bez albuma imaju jedan NULL-prošireni red
SELECT
    ar.artist_id,
    ar.name,
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS album_count
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
GROUP BY ar.artist_id, ar.name
HAVING COUNT(al.album_id) = 0
ORDER BY ar.artist_id
LIMIT 10;
