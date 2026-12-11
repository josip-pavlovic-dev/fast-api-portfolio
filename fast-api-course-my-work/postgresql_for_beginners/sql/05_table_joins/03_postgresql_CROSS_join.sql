-- Vežbe za PostgreSQL CROSS JOIN.
-- Lekcija: ../../05_table_joins/03_postgresql_CROSS_join.md
-- Pokreni nad chinook_postgresql_practice na portu 5433; svi blokovi su read-only.

-- @block Vežba 1: Prvih deset kombinacija album–tip medija
SELECT
    a.album_id,
    a.title AS album_title,
    a.artist_id,
    m.media_type_id,
    m.name AS media_type_name
FROM public.albums AS a
CROSS JOIN public.media_types AS m
ORDER BY a.album_id, m.media_type_id
LIMIT 10;

-- @block Vežba 2: Broj redova ulaznih tabela i Dekartovog proizvoda
SELECT
    (SELECT COUNT(*) FROM public.albums) AS album_rows,
    (SELECT COUNT(*) FROM public.media_types) AS media_type_rows,
    COUNT(*) AS combinations
FROM public.albums AS a
CROSS JOIN public.media_types AS m;

-- @block Vežba 3: CROSS JOIN i INNER JOIN ON TRUE daju isti proizvod
SELECT
    (
        SELECT COUNT(*)
        FROM public.albums AS a
        CROSS JOIN public.media_types AS m
    ) AS cross_join_rows,
    (
        SELECT COUNT(*)
        FROM public.albums AS a
        INNER JOIN public.media_types AS m
            ON TRUE
    ) AS inner_join_on_true_rows;

-- @block Vežba 4: Filter u WHERE ograničava kombinacije
SELECT
    a.album_id,
    a.title AS album_title,
    m.media_type_id,
    m.name AS media_type_name
FROM public.albums AS a
CROSS JOIN public.media_types AS m
WHERE m.media_type_id <= 2
ORDER BY a.album_id, m.media_type_id
LIMIT 10;

-- @block Vežba 5: Prazna ulazna tabela daje nula kombinacija
SELECT COUNT(*) AS combinations
FROM (
    SELECT album_id
    FROM public.albums
    WHERE FALSE
) AS empty_albums
CROSS JOIN public.media_types AS m;
