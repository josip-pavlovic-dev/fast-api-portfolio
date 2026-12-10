-- @block Vežba 1: Sortiranje po naslovu i razrešavanje jednakih vrednosti
-- Lekcija: ../../02_retriving_data_and_manipulating_data/04_sorting_data_using_order_by_clause.md
SELECT album_id, title
FROM albums
ORDER BY title ASC, album_id ASC
LIMIT 10;

-- @block Vežba 2: NULL vrednosti na početku
SELECT track_id, composer
FROM tracks
ORDER BY composer ASC NULLS FIRST, track_id ASC
LIMIT 10;

-- @block Vežba 3: NULL vrednosti na kraju
SELECT track_id, composer
FROM tracks
ORDER BY composer ASC NULLS LAST, track_id ASC
LIMIT 10;
