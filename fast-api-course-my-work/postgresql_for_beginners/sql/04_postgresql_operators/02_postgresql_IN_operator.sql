-- @block Vežba 1: Medijski tipovi 1 ili 2
-- Lekcija: ../../04_postgresql_operators/02_postgresql_IN_operator.md
SELECT track_id, name, media_type_id
FROM tracks
WHERE media_type_id IN (1, 2)
ORDER BY name, track_id
LIMIT 10;

-- @block Vežba 2: Kupci iz Brazila ili Kanade
SELECT customer_id, first_name, last_name, country
FROM customers
WHERE country IN ('Brazil', 'Canada')
ORDER BY country, last_name, customer_id
LIMIT 10;

-- @block Vežba 3: IN sa podupitom
SELECT t.track_id, t.name
FROM tracks AS t
WHERE t.track_id IN (
    SELECT ii.track_id
    FROM invoice_items AS ii
    WHERE ii.invoice_id = 1
)
ORDER BY t.track_id;

-- @block Vežba 4: NULL u listi utiče na NOT IN
SELECT
    3 IN (1, 2, NULL) AS in_sa_null,
    3 NOT IN (1, 2, NULL) AS not_in_sa_null;
