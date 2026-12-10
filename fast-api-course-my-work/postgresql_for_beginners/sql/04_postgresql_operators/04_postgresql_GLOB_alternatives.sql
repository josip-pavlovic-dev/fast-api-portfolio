-- @block Vežba 1: SIMILAR TO kao jedna alternativa za jednostavan GLOB obrazac
-- Lekcija: ../../04_postgresql_operators/04_postgresql_GLOB_alternatives.md
SELECT track_id, name
FROM tracks
WHERE name SIMILAR TO '[Mm]an%'
ORDER BY name, track_id
LIMIT 10;

-- @block Vežba 2: POSIX regularni izraz koji razlikuje velika i mala slova
SELECT track_id, name
FROM tracks
WHERE name ~ '^[Mm]an.*$'
ORDER BY name, track_id
LIMIT 10;

-- @block Vežba 3: POSIX regularni izraz bez razlikovanja velikih i malih slova
SELECT track_id, name
FROM tracks
WHERE name ~* '^man.*$'
ORDER BY name, track_id
LIMIT 10;
