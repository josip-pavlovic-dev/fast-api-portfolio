-- @block Vežba 1: Poređenje numeričke vrednosti
-- Lekcija: ../../02_retriving_data_and_manipulating_data/06_filtering_data_with_where_clause.md
SELECT album_id, title
FROM albums
WHERE artist_id = 1
ORDER BY album_id;

-- @block Vežba 2: Poređenje tekstualne vrednosti
SELECT customer_id, first_name, last_name
FROM customers
WHERE country = 'USA'
ORDER BY last_name, first_name, customer_id;

-- @block Vežba 3: Kombinovanje AND i OR uslova
SELECT customer_id, first_name, last_name, country, city
FROM customers
WHERE country = 'USA'
  AND (city = 'Boston' OR city = 'New York')
ORDER BY city, last_name, first_name;

-- @block Vežba 4: LIKE sa malim početnim slovom
SELECT album_id, title
FROM albums
WHERE title LIKE 'b%'
ORDER BY title, album_id;

-- @block Vežba 5: PostgreSQL ILIKE ne razlikuje velika i mala slova
SELECT album_id, title
FROM albums
WHERE title ILIKE 'b%'
ORDER BY title, album_id;
