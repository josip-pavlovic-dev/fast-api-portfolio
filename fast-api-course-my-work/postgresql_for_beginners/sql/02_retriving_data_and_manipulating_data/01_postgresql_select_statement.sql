-- @block Vežba 1: SELECT izrazi bez tabele
-- Lekcija: ../../02_retriving_data_and_manipulating_data/01_postgresql_select_statement.md
SELECT
    7 + 7 AS zbir,
    5 / 2 AS celobrojno_deljenje,
    5.0 / 2 AS decimalno_deljenje,
    5 > 2 AS uslov;

-- @block Vežba 2: Čitanje iz Chinook tabele
SELECT title
FROM albums
ORDER BY album_id
LIMIT 3;
