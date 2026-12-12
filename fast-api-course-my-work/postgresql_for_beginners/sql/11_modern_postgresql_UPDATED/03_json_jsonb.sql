-- Oblast 11, lekcija 03: JSON i JSONB u PostgreSQL-u
-- Teorija:
--   ../../11_modern_postgresql_UPDATED/03_postgresql_json_and_jsonb.md
-- SQLAlchemy:
--   ../../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/03_json_jsonb.py
--
-- Svi primeri su read-only i namenjeni bazi brightwater_postgresql_practice
-- na portu 5433. Pokreni pojedinačni blok kroz Run Selected Query ili učitaj
-- ceo fajl u psql nakon provere baze i porta.
-- Ne postoji zaseban CLI .txt fajl: primeri su običan SQL.

-- @block 1: JSONB dokumenti i direktno izdvajanje
SELECT
    product_id,
    product_name,
    attributes -> 'material' AS material_json,
    attributes ->> 'material' AS material_text,
    attributes -> 'size_in' AS size_in_json,
    jsonb_typeof(attributes -> 'size_in') AS size_in_json_type
FROM products
WHERE attributes ? 'material'
ORDER BY product_id
LIMIT 10;

-- @block 2: Uslov po izdvojenom tekstu
SELECT product_name
FROM products
WHERE attributes ->> 'material' = 'copper'
ORDER BY product_name;

-- @block 3: Ugnježdena putanja, JSON rezultat i tekstualni rezultat
SELECT
    '{"dimensions":{"width":30,"height":12}}'::jsonb
        -> 'dimensions' ->> 'width' AS chained_width,
    '{"dimensions":{"width":30,"height":12}}'::jsonb
        #> '{dimensions,width}' AS width_json,
    '{"dimensions":{"width":30,"height":12}}'::jsonb
        #>> '{dimensions,width}' AS width_text;

-- @block 4: JSON tip i bezbedan numerički cast
SELECT
    product_name,
    CASE
        WHEN jsonb_typeof(attributes -> 'size_in') = 'number'
            THEN (attributes ->> 'size_in')::numeric
    END AS size_in_numeric
FROM products
WHERE attributes ? 'size_in'
ORDER BY product_id
LIMIT 10;

-- @block 5: SQL NULL, nedostajući ključ i JSON null
WITH samples(label, document) AS (
    VALUES
        ('SQL NULL'::text, NULL::jsonb),
        ('missing key', '{}'::jsonb),
        ('JSON null property', '{"material":null}'::jsonb),
        ('string property', '{"material":"copper"}'::jsonb)
)
SELECT
    label,
    document IS NULL AS document_is_sql_null,
    jsonb_typeof(document) AS document_type,
    document ? 'material' AS material_key_exists,
    jsonb_typeof(document -> 'material') AS material_json_type,
    document ->> 'material' AS material_text,
    (document ->> 'material') IS NULL AS material_text_is_sql_null
FROM samples
ORDER BY label;

-- @block 6: Postojanje ključa na najvišem nivou
SELECT product_name
FROM products
WHERE attributes ? 'color'
ORDER BY product_name;

-- @block 7: JSONB strukturno sadržavanje
SELECT product_name
FROM products
WHERE attributes @> '{"material":"copper"}'::jsonb
ORDER BY product_name;

-- @block 8: JSONB objekat pretvoren u redove
SELECT
    p.product_name,
    j.key,
    j.value,
    jsonb_typeof(j.value) AS value_type
FROM products AS p
CROSS JOIN LATERAL jsonb_each(p.attributes) AS j(key, value)
WHERE p.product_id <= 4
ORDER BY p.product_id, j.key;

-- @block 9: Broj proizvoda po materijalu
SELECT
    j.value AS material,
    COUNT(*) AS products
FROM products AS p
CROSS JOIN LATERAL jsonb_each_text(
    CASE
        WHEN jsonb_typeof(p.attributes) = 'object' THEN p.attributes
        ELSE '{}'::jsonb
    END
) AS j(key, value)
WHERE j.key = 'material'
GROUP BY j.value
ORDER BY products DESC, material;

-- @block 10: JSONB niz i njegovi tekstualni elementi
SELECT element.value
FROM jsonb_array_elements_text('["red","blue","green"]'::jsonb)
    AS element(value);

-- @block 11: JSON i JSONB tekstualna normalizacija i duplirani ključ
SELECT
    '{ "b": 1, "a": 2 }'::json AS json_text,
    '{ "b": 1, "a": 2 }'::jsonb AS jsonb_value,
    '{"material":"steel","material":"copper"}'::jsonb ->> 'material'
        AS retained_duplicate_key;
