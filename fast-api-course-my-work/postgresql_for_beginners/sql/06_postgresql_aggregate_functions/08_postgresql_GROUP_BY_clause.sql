-- Oblast 06, lekcija 08: PostgreSQL GROUP BY
-- Teorija: ../../06_postgresql_aggregate_functions/08_postgresql_GROUP_BY_clause.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: izaberi pojedinačni blok ili označeni upit i koristi Run Selected Query.

-- @block Vežba 1: Više agregata po albumu
SELECT
    album_id,
    COUNT(*) AS track_count,
    MIN(milliseconds) AS shortest_ms,
    MAX(milliseconds) AS longest_ms,
    ROUND(AVG(milliseconds), 2) AS average_ms,
    SUM(milliseconds) AS total_ms
FROM public.tracks
WHERE album_id IS NOT NULL
GROUP BY album_id
ORDER BY album_id
LIMIT 10;

-- @block Vežba 2: Grupisanje po kombinaciji države i grada
SELECT
    billing_country,
    billing_city,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total
FROM public.invoices
GROUP BY billing_country, billing_city
ORDER BY billing_country, billing_city
LIMIT 10;

-- @block Vežba 3: Grupisanje po izrazu za mesec
SELECT
    date_trunc('month', invoice_date) AS invoice_month,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total
FROM public.invoices
GROUP BY date_trunc('month', invoice_date)
ORDER BY invoice_month
LIMIT 12;

-- @block Vežba 4: WHERE uklanja ulazne redove pre grupisanja
SELECT
    album_id,
    COUNT(*) AS tracks_at_least_one_minute,
    ROUND(AVG(milliseconds), 2) AS average_ms
FROM public.tracks
WHERE album_id IS NOT NULL
  AND milliseconds >= 60000
GROUP BY album_id
ORDER BY tracks_at_least_one_minute DESC, album_id
LIMIT 10;

-- @block Ivični slučaj: NULL ključ i grupa sa samo NULL iznosima
WITH sample(category, amount) AS (
    VALUES
        ('food'::text, 10::numeric),
        (NULL::text, 5::numeric),
        (NULL::text, 7::numeric),
        ('food'::text, 2::numeric),
        ('empty'::text, NULL::numeric),
        ('empty'::text, NULL::numeric)
)
SELECT
    category,
    COUNT(*) AS row_count,
    COUNT(amount) AS non_null_amounts,
    SUM(amount) AS total
FROM sample
GROUP BY category
ORDER BY category NULLS FIRST;

-- @block Ivični slučaj: prazan ulaz sa GROUP BY
SELECT
    album_id,
    COUNT(*) AS track_count
FROM public.tracks
WHERE FALSE
GROUP BY album_id;

-- Prazan ulaz ne formira grupe, pa upit vraća nula redova.

-- @block Ivični slučaj: prazan ulaz bez GROUP BY
SELECT
    COUNT(*) AS input_rows,
    SUM(milliseconds) AS total_ms
FROM public.tracks
WHERE FALSE;

-- Bez GROUP BY postoji jedna implicitna grupa: COUNT je 0, a SUM je NULL.

-- @block Vežba 5: Broj računa po državi
SELECT
    billing_country,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total
FROM public.invoices
GROUP BY billing_country
ORDER BY invoice_count DESC, billing_country
LIMIT 10;

-- @block Ivični slučaj: LEFT JOIN i broj stvarno povezanih albuma
WITH artists(artist_id, artist_name) AS (
    VALUES
        (1::integer, 'Artist without album'::text),
        (2, 'Artist with album')
),
albums(album_id, artist_id) AS (
    VALUES (101::integer, 2::integer)
)
SELECT
    ar.artist_id,
    ar.artist_name,
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS album_count
FROM artists AS ar
LEFT JOIN albums AS al
    ON al.artist_id = ar.artist_id
GROUP BY ar.artist_id, ar.artist_name
ORDER BY ar.artist_id;

-- @block Vežba 6: Broj albuma i numera po izvođaču
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    COUNT(DISTINCT al.album_id) AS album_count,
    COUNT(t.track_id) AS track_count
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
LEFT JOIN public.tracks AS t
    ON t.album_id = al.album_id
GROUP BY ar.artist_id, ar.name
ORDER BY track_count DESC, ar.artist_id
LIMIT 10;

-- @block PostgreSQL specifičnost: primarni ključ određuje ostale kolone albuma
SELECT
    al.album_id,
    al.title,
    COUNT(t.track_id) AS track_count
FROM public.albums AS al
LEFT JOIN public.tracks AS t
    ON t.album_id = al.album_id
GROUP BY al.album_id
ORDER BY al.album_id
LIMIT 10;

-- PostgreSQL prepoznaje funkcionalnu zavisnost title od primarnog ključa album_id.
-- Za prenosiviji oblik navedi i al.title u GROUP BY.
