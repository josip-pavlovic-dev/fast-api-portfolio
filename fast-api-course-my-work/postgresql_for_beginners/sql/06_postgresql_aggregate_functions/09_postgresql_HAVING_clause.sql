-- Oblast 06, lekcija 09: PostgreSQL HAVING
-- Teorija: ../../06_postgresql_aggregate_functions/09_postgresql_HAVING_clause.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: izaberi pojedinačni blok ili označeni upit i koristi Run Selected Query.

-- @block Vežba 1: Albumi sa 18 do 20 numera, uključujući granice
SELECT
    album_id,
    COUNT(*) AS track_count
FROM public.tracks
GROUP BY album_id
HAVING COUNT(*) BETWEEN 18 AND 20
ORDER BY album_id;

-- U trenutnoj kopiji rezultat sadrži 16 albuma.

-- @block Vežba 2: Agregat u HAVING-u ne mora biti prikazan u SELECT-u
SELECT
    album_id,
    COUNT(*) AS track_count
FROM public.tracks
GROUP BY album_id
HAVING MAX(milliseconds) > 300000
ORDER BY MAX(milliseconds) DESC, album_id
LIMIT 10;

-- @block Vežba 3: WHERE filtrira numere, HAVING filtrira grupe
SELECT
    album_id,
    COUNT(*) AS qualifying_track_count
FROM public.tracks
WHERE milliseconds >= 180000
GROUP BY album_id
HAVING COUNT(*) >= 3
ORDER BY qualifying_track_count DESC, album_id
LIMIT 10;

-- @block Vežba 4: Više agregatnih uslova u HAVING-u
SELECT
    billing_country,
    COUNT(*) AS invoice_count,
    SUM(total) AS invoice_total
FROM public.invoices
GROUP BY billing_country
HAVING COUNT(*) >= 20
   AND SUM(total) > 150
ORDER BY SUM(total) DESC, billing_country;

-- @block Vežba 5: FILTER menja jedan agregat, HAVING celu grupu
SELECT
    billing_country,
    COUNT(*) AS invoice_count,
    COUNT(*) FILTER (WHERE total >= 10) AS invoices_at_least_10,
    SUM(total) FILTER (WHERE total >= 10) AS subtotal_at_least_10
FROM public.invoices
GROUP BY billing_country
HAVING COUNT(*) >= 20
ORDER BY invoice_count DESC, billing_country
LIMIT 10;

-- @block Ivični slučaj: HAVING bez GROUP BY zadržava implicitnu grupu
SELECT
    COUNT(*) AS invoice_count,
    SUM(total) AS total_amount
FROM public.invoices
HAVING COUNT(*) >= 400;

-- U trenutnoj kopiji vraća jedan red: 412 računa i zbir 2328.60.

-- @block Ivični slučaj: HAVING može da odbaci implicitnu grupu
SELECT
    COUNT(*) AS invoice_count,
    SUM(total) AS total_amount
FROM public.invoices
HAVING COUNT(*) >= 500;

-- Ne vraća redove jer jedina grupa ne ispunjava uslov.

-- @block Ivični slučaj: prazna implicitna grupa sa COUNT(*) = 0
SELECT COUNT(*) AS input_rows
FROM public.invoices
WHERE FALSE
HAVING COUNT(*) = 0;

-- Vraća jedan red sa 0: agregat bez GROUP BY ima implicitnu grupu.

-- @block Ivični slučaj: prazan grupisani ulaz nema grupu koju HAVING može da zadrži
SELECT
    billing_country,
    COUNT(*) AS invoice_count
FROM public.invoices
WHERE FALSE
GROUP BY billing_country
HAVING COUNT(*) = 0;

-- Vraća nula redova jer prazan ulaz ne formira nijednu grupu.

-- @block Ivični slučaj: NULL agregat ne prolazi poređenje u HAVING-u
WITH sample(group_id, value) AS (
    VALUES
        (1, NULL::numeric),
        (1, NULL::numeric),
        (2, 5::numeric),
        (2, 0::numeric)
)
SELECT
    group_id,
    COUNT(*) AS row_count,
    SUM(value) AS total
FROM sample
GROUP BY group_id
HAVING SUM(value) > 0
ORDER BY group_id;

-- Vraća samo grupu 2; za grupu 1 je SUM(value) NULL, a NULL > 0 nije TRUE.

-- @block Vežba 6: Pronađi izvođače bez albuma
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    COUNT(*) AS joined_rows,
    COUNT(al.album_id) AS album_count
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
GROUP BY ar.artist_id, ar.name
HAVING COUNT(al.album_id) = 0
ORDER BY ar.artist_id
LIMIT 10;

-- COUNT(*) je 1 za NULL-prošireni red; COUNT(al.album_id) je 0 bez albuma.

-- @block Vežba 7: Uslov nad redovima u WHERE, uslov nad grupom u HAVING
SELECT
    billing_country,
    COUNT(*) AS qualifying_invoice_count,
    SUM(total) AS qualifying_invoice_total
FROM public.invoices
WHERE total >= 10
GROUP BY billing_country
HAVING COUNT(*) >= 5
ORDER BY qualifying_invoice_count DESC, billing_country;
