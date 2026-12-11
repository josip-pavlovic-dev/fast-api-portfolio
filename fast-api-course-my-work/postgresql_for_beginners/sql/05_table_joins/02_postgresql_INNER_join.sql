-- Vežbe za PostgreSQL INNER JOIN.
-- Lekcija: ../../05_table_joins/02_postgresql_INNER_join.md
-- Pokreni nad chinook_postgresql_practice na portu 5433; svi blokovi su read-only.

-- @block Vežba 1: Prvih pet numera sa pripadajućim albumom
SELECT
    t.track_id,
    t.name AS track_name,
    a.album_id,
    a.title AS album_title
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
ORDER BY t.track_id
LIMIT 5;

-- @block Vežba 2: Broj redova spoja, numera i albuma
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT t.track_id) AS distinct_tracks,
    COUNT(DISTINCT a.album_id) AS albums_in_result
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id;

-- @block Vežba 3: Albumi sortirani po broju numera
SELECT
    a.album_id,
    a.title AS album_title,
    COUNT(t.track_id) AS track_count
FROM public.albums AS a
INNER JOIN public.tracks AS t
    ON t.album_id = a.album_id
GROUP BY a.album_id, a.title
ORDER BY track_count DESC, a.album_id
LIMIT 5;

-- @block Vežba 4: Jedinstvena lista albuma koji imaju numere
SELECT DISTINCT
    a.album_id,
    a.title AS album_title
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
ORDER BY a.album_id;

-- @block Vežba 5: Filter naslova albuma u ON
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT t.track_id) AS distinct_tracks
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
   AND a.title LIKE 'A%';

-- @block Vežba 6: Isti filter naslova albuma u WHERE
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT t.track_id) AS distinct_tracks
FROM public.tracks AS t
INNER JOIN public.albums AS a
    ON a.album_id = t.album_id
WHERE a.title LIKE 'A%';

-- @block Vežba 7: Uporedi INNER JOIN sa LEFT JOIN-om nad tracks
SELECT
    COUNT(*) AS track_rows,
    COUNT(a.album_id) AS tracks_with_album,
    SUM(CASE WHEN a.album_id IS NULL THEN 1 ELSE 0 END) AS tracks_without_album
FROM public.tracks AS t
LEFT JOIN public.albums AS a
    ON a.album_id = t.album_id;

-- @block Vežba 8: Numere koje nemaju odgovarajući album
SELECT
    t.track_id,
    t.name AS track_name
FROM public.tracks AS t
LEFT JOIN public.albums AS a
    ON a.album_id = t.album_id
WHERE a.album_id IS NULL
ORDER BY t.track_id;
