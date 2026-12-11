-- Uvodne read-only vežbe za PostgreSQL agregatne funkcije.
-- Pokreni pojedinačni SQL upit pomoću Run Selected Query.
-- Baza: chinook_postgresql_practice, PostgreSQL klaster na portu 5433.

-- @block
-- Agregati nad celom tabelom i tipovi nekoliko rezultata.
SELECT
    COUNT(*) AS invoice_count,
    COUNT(total) AS non_null_totals,
    COUNT(DISTINCT total) AS distinct_total_values,
    SUM(total) AS total_amount,
    AVG(total) AS average_amount,
    MIN(total) AS minimum_amount,
    MAX(total) AS maximum_amount,
    pg_typeof(COUNT(*)) AS count_type,
    pg_typeof(SUM(total)) AS sum_type,
    pg_typeof(AVG(total)) AS average_type
FROM public.invoices;

-- @block
-- Agregati se računaju zasebno za svaku državu.
SELECT
    billing_country,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total,
    AVG(total) AS average_invoice
FROM public.invoices
GROUP BY billing_country
ORDER BY invoice_count DESC, billing_country
LIMIT 5;

-- @block
-- HAVING uklanja grupe nakon što su formirane.
SELECT
    billing_country,
    COUNT(*) AS invoice_count
FROM public.invoices
GROUP BY billing_country
HAVING COUNT(*) >= 20
ORDER BY invoice_count DESC, billing_country;

-- @block
-- STRING_AGG spaja tekst; ORDER BY unutar agregata uređuje elemente u stringu.
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    STRING_AGG(al.title, ', ' ORDER BY al.title) AS album_titles
FROM public.artists AS ar
INNER JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
GROUP BY ar.artist_id, ar.name
ORDER BY ar.artist_id
LIMIT 5;

-- @block
-- COUNT(*) broji i red čija je vrednost NULL; ostali ovde prikazani
-- agregati obrađuju samo neprazne vrednosti.
WITH sample(value) AS (
    VALUES (10::numeric), (20::numeric), (NULL::numeric)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_values,
    SUM(value) AS value_sum,
    AVG(value) AS value_average,
    MIN(value) AS minimum_value,
    MAX(value) AS maximum_value
FROM sample;

-- @block
-- Agregat bez GROUP BY vraća jedan red i kada WHERE ne propusti nijedan red.
SELECT
    COUNT(*) AS input_rows,
    COUNT(total) AS non_null_totals,
    SUM(total) AS total_sum,
    AVG(total) AS average_total,
    MIN(total) AS minimum_total,
    MAX(total) AS maximum_total
FROM public.invoices
WHERE FALSE;

-- @block
-- Prazan ulaz sa GROUP BY nema grupa, pa vraća nula redova.
SELECT
    billing_country,
    COUNT(*) AS invoice_count
FROM public.invoices
WHERE FALSE
GROUP BY billing_country;

-- @block
-- Posle JOIN-a COUNT(*) broji parove, dok DISTINCT broji jedinstvene entitete.
SELECT
    COUNT(*) AS track_album_pairs,
    COUNT(DISTINCT t.track_id) AS distinct_tracks,
    COUNT(DISTINCT a.album_id) AS distinct_albums
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id;
