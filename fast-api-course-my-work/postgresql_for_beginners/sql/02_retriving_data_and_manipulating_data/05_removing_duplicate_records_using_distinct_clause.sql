-- @block Vežba 1: Jedinstvene države kupaca
-- Lekcija: ../../02_retriving_data_and_manipulating_data/05_removing_duplicate_records_using_distinct_clause.md
SELECT DISTINCT country
FROM customers
ORDER BY country;

-- @block Vežba 2: Jedinstveni parovi država i gradova
SELECT DISTINCT country, city
FROM customers
ORDER BY country, city;

-- @block Vežba 3: PostgreSQL DISTINCT ON — jedan album po izvođaču
SELECT DISTINCT ON (artist_id)
    artist_id,
    album_id,
    title
FROM albums
ORDER BY artist_id, title, album_id;
