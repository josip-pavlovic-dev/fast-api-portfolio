-- Oblast 12, lekcija 01: Import and export CSV and JSON files
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.md
-- CLI izvozni primer:
-- ../../../playground/cli/07_export_CSV_and_JSON.txt
-- CLI uvozni primer:
-- ../../../playground/cli/08_import_CSV_staging_in_memory.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.py
--
-- Pokreni iz root-a u memorijskoj bazi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/01_import_and_export_CSV_and_JSON_files.sql
--
-- Skripta ne menja Brightwater bazu.

-- @block 1: Read-only Brightwater izvor
ATTACH DATABASE 'file:fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db?mode=ro'
AS brightwater_source;

-- @block 2: Oktobarske porudžbine za CSV izvoz
SELECT COUNT(*) AS october_order_count
FROM brightwater_source.orders
WHERE order_date >= '2026-10-01'
  AND order_date < '2026-11-01';

SELECT
    order_id,
    customer_id,
    channel,
    order_date,
    status
FROM brightwater_source.orders
WHERE order_date >= '2026-10-01'
  AND order_date < '2026-11-01'
ORDER BY order_id
LIMIT 10;

-- @block 3: Prodavnice za JSON izvoz
SELECT COUNT(*) AS store_count
FROM brightwater_source.stores;

SELECT
    store_id,
    store_name,
    city,
    state,
    opened_on,
    sq_ft
FROM brightwater_source.stores
ORDER BY store_id;

-- @block 4: Uvezi 5 proizvoda u tipiziranu staging tabelu
-- Ovo simulira uspešan .import --csv --skip 1 iza iste memorijske sesije.
DROP TABLE IF EXISTS main.new_products_typed;

CREATE TABLE main.new_products_typed (
    sku TEXT PRIMARY KEY,
    product_name TEXT NOT NULL,
    category_id INTEGER NOT NULL,
    supplier_id INTEGER,
    unit_price REAL NOT NULL,
    unit_cost REAL NOT NULL,
    attributes TEXT CHECK(json_valid(attributes))
);

INSERT INTO main.new_products_typed (
    sku,
    product_name,
    category_id,
    supplier_id,
    unit_price,
    unit_cost,
    attributes
) VALUES
    ('BW-13-061', 'Copper Kettle 2qt', 13, 3, 64.99, 29.1,
     '{"material": "copper", "capacity_qt": 2}'),
    ('BW-07-062', 'Stoneware Mug Set of 4', 7, 6, 28.0, 11.9,
     '{"color": "sand", "pieces": 4}'),
    ('BW-08-063', 'Rattan Table Lamp', 8, 4, 79.0, 33.4,
     '{"material": "rattan"}'),
    ('BW-10-064', 'Linen Pillowcase Pair', 10, 2, 34.0, 13.8,
     '{"material": "linen", "color": "sage"}'),
    ('BW-12-065', 'Teak Side Table', 12, 5, 159.0, 71.2,
     '{"material": "teak", "outdoor": true}');

-- @block 5: Tipovi i validnost
SELECT COUNT(*) AS staging_rows
FROM main.new_products_typed;

SELECT
    sku,
    typeof(category_id) AS category_type,
    typeof(unit_price) AS price_type,
    json_valid(attributes) AS valid_json
FROM main.new_products_typed
ORDER BY sku;

-- @block 6: Provere stranih ključeva u read-only Brightwater izvoru
SELECT COUNT(*) AS missing_categories
FROM main.new_products_typed AS n
WHERE NOT EXISTS (
    SELECT 1
    FROM brightwater_source.categories AS c
    WHERE c.category_id = n.category_id
);

SELECT COUNT(*) AS missing_suppliers
FROM main.new_products_typed AS n
WHERE n.supplier_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM brightwater_source.suppliers AS s
      WHERE s.supplier_id = n.supplier_id
  );

-- @block 7: Duplikati SKU i nevažeći JSON
SELECT COUNT(*) AS duplicate_skus
FROM (
    SELECT sku
    FROM main.new_products_typed
    GROUP BY sku
    HAVING COUNT(*) > 1
);

SELECT COUNT(*) AS invalid_json_rows
FROM main.new_products_typed
WHERE NOT json_valid(attributes);

-- @block 8: Provera polja pre prenosa u products
SELECT
    sku,
    product_name,
    category_id,
    supplier_id,
    CAST(unit_price AS TEXT) AS unit_price_text,
    CAST(unit_cost AS TEXT) AS unit_cost_text,
    json_extract(attributes, '$.material') AS material,
    json_extract(attributes, '$.color') AS color
FROM main.new_products_typed
ORDER BY sku;
