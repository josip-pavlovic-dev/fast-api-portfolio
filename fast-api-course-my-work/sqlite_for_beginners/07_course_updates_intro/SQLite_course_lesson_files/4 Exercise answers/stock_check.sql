-- Automate a report, exercise answer: export all discontinued products to a CSV file
-- Run from the terminal:   sqlite3 brightwater.db ".read stock_check.sql"
.bail on
.headers on
.mode csv
.output discontinued_products.csv
SELECT product_id, sku, product_name, category_id, unit_price
FROM products
WHERE discontinued = 1
ORDER BY product_name;
.output stdout
