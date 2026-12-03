-- Oblast 11, lekcija 03: JSON u SQLite-u
-- Teorija:
-- ../../../11_modern_SQLite_UPDATED/03_JSON_in_SQLite.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.py
--
-- Pokreni samo nad Brightwater radnom kopijom u read-only režimu:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/03_JSON_in_SQLite.sql

-- @block 1: json_valid i json_extract
SELECT
    product_id,
    product_name,
    json_valid(attributes) AS valid_json,
    json_extract(attributes, '$.material') AS material
FROM products
LIMIT 10;

-- @block 2: JSON arrow dvojna strelica
SELECT
    product_name,
    attributes ->> '$.color' AS color
FROM products
WHERE attributes ->> '$.color' IS NOT NULL
ORDER BY product_name;

-- @block 3: Broj proizvoda sa color
SELECT
    COUNT(*) AS color_products
FROM products
WHERE attributes ->> '$.color' IS NOT NULL;

-- @block 4: Namerni pogrešan single-arrow upit
-- Očekivano je nula ili različit rezultat zavisno od JSON prikaza.
-- Ovaj upit ostaje kao komentar jer je namerno pogrešan.
-- SELECT product_name
-- FROM products
-- WHERE attributes -> '$.color' = 'sand';

-- @block 5: Ispravni sand upit sa ->>
SELECT product_name
FROM products
WHERE attributes ->> '$.color' = 'sand'
ORDER BY product_name;

-- @block 6: Kupci bakarnog materijala
SELECT product_name
FROM products
WHERE attributes ->> '$.material' = 'copper'
ORDER BY product_name;

-- @block 7: Broj proizvoda po materijalu kroz json_each
SELECT
    j.value AS material,
    COUNT(*) AS products
FROM products AS p,
     json_each(p.attributes) AS j
WHERE j.key = 'material'
GROUP BY j.value
ORDER BY products DESC, material;

-- @block 8: Materijal i JSON tip
SELECT
    product_name,
    json_extract(attributes, '$.material') AS material,
    json_type(attributes, '$.material') AS material_type,
    json_extract(attributes, '$.size_in') AS size_in,
    json_type(attributes, '$.size_in') AS size_type
FROM products
LIMIT 10;

-- @block 9: json_each jedinstveni elementi proizvoda
SELECT
    p.product_name,
    j.key,
    j.value,
    j.type
FROM products AS p,
     json_each(p.attributes) AS j
WHERE p.product_id <= 4
ORDER BY p.product_id, j.key;
