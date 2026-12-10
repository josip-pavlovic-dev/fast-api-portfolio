-- @block Vežba 1: Sve kolone iz tabele
-- Lekcija: ../../02_retriving_data_and_manipulating_data/02_querying_data_from_all_columns_in_a_table.md
SELECT *
FROM albums
ORDER BY album_id
LIMIT 5;

-- @block Vežba 2: Sve kolone eksplicitno kvalifikovane imenom tabele
SELECT albums.*
FROM albums
ORDER BY albums.album_id
LIMIT 5;
