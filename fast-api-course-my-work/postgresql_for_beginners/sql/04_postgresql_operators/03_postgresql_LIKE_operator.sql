-- @block Vežba 1: Prefiks uz LIKE
-- Lekcija: ../../04_postgresql_operators/03_postgresql_LIKE_operator.md
SELECT track_id, name
FROM tracks
WHERE name LIKE 'Wild%'
ORDER BY name, track_id;

-- @block Vežba 2: LIKE traži podniz
SELECT track_id, name
FROM tracks
WHERE name LIKE '%Wild%'
ORDER BY name, track_id
LIMIT 10;

-- @block Vežba 3: LIKE sa malim početnim slovom ne nalazi velika slova
SELECT track_id, name
FROM tracks
WHERE name LIKE 'wild%'
ORDER BY name, track_id;

-- @block Vežba 4: ILIKE ne razlikuje velika i mala slova
SELECT track_id, name
FROM tracks
WHERE name ILIKE 'wild%'
ORDER BY name, track_id;

-- @block Vežba 5: ESCAPE omogućava doslovnu pretragu znakova % i _
SELECT '100%_ready!' LIKE '%100!%!_ready!!%' ESCAPE '!' AS literal_search;
