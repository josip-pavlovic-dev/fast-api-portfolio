-- SQLite for Beginners - Import and export: CSV and JSON files (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
.headers on
.mode csv
.once october_orders.csv
SELECT * FROM orders WHERE order_date BETWEEN '2026-10-01' AND '2026-10-31';
.shell dir /b *.csv
.mode json
.once stores.json
SELECT * FROM stores;
.shell type stores.json
.import --csv new_products.csv new_products
.mode table
SELECT sku, product_name, category_id, unit_price FROM new_products;
CREATE TABLE new_products3 (sku TEXT, product_name TEXT, category_id INTEGER,
  supplier_id INTEGER, unit_price REAL, unit_cost REAL, attributes TEXT);
.import --csv new_products.csv new_products3
SELECT sku, product_name, unit_price FROM new_products3;
DELETE FROM new_products3;
.import --csv --skip 1 new_products.csv new_products3
SELECT sku, product_name, unit_price FROM new_products3;
