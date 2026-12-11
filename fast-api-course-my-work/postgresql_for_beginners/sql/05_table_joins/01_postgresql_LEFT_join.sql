-- Vežbe za PostgreSQL LEFT JOIN.
-- Lekcija: ../../05_table_joins/01_postgresql_LEFT_join.md
-- Pokreni nad chinook_postgresql_practice na portu 5433; svi blokovi su read-only.

-- @block Vežba 1: LEFT JOIN čuva izvođače i prikazuje njihove albume
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    al.album_id,
    al.title AS album_title
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
ORDER BY ar.artist_id, al.album_id
LIMIT 10;

-- @block Vežba 2: Broj redova, izvođača, albuma i null-proširenih redova
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT ar.artist_id) AS distinct_artists,
    COUNT(al.album_id) AS matched_albums,
    SUM(CASE WHEN al.album_id IS NULL THEN 1 ELSE 0 END) AS artists_without_albums
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id;

-- @block Vežba 3: Izvođači bez ijednog albuma
SELECT
    ar.artist_id,
    ar.name AS artist_name
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
WHERE al.album_id IS NULL
ORDER BY ar.artist_id;

-- @block Vežba 4: Filter u ON čuva sve izvođače
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT ar.artist_id) AS distinct_artists,
    COUNT(al.album_id) AS matched_a_albums,
    SUM(CASE WHEN al.album_id IS NULL THEN 1 ELSE 0 END) AS null_extended_rows
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
   AND al.title LIKE 'A%';

-- @block Vežba 5: Isti filter u WHERE izostavlja izvođače bez poklapanja
SELECT
    COUNT(*) AS matching_album_rows,
    COUNT(DISTINCT ar.artist_id) AS artists_with_matching_album
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
WHERE al.title LIKE 'A%';

-- @block Vežba 6: NULL položaj u PostgreSQL-u može se navesti eksplicitno
SELECT
    ar.artist_id,
    ar.name AS artist_name,
    al.album_id,
    al.title AS album_title
FROM public.artists AS ar
LEFT JOIN public.albums AS al
    ON al.artist_id = ar.artist_id
ORDER BY al.album_id ASC NULLS FIRST, ar.artist_id
LIMIT 10;
