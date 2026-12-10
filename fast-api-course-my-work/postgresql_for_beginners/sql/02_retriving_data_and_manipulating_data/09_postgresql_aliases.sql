-- @block Vežba 1: Alias kolona u rezultatu
-- Lekcija: ../../02_retriving_data_and_manipulating_data/09_postgresql_aliases.md
SELECT album_id AS id, title AS album_title
FROM albums
ORDER BY album_title, id
LIMIT 5;

-- @block Vežba 2: Alias tabele za kraće kvalifikovanje kolona
SELECT a.album_id, a.title
FROM albums AS a
ORDER BY a.album_id
LIMIT 5;

-- @block Vežba 3: Alias sa razmakom mora se citirati
SELECT title AS "Album title"
FROM albums
ORDER BY title
LIMIT 3;
