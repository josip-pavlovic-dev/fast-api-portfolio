-- SQLite for Beginners - Full-text search with FTS5 (terminal commands)
-- Typed in the Windows terminal and at the sqlite3 prompt, in the order shown in the video.
-- Lines starting with  C:\>  are typed at the Windows command prompt, not inside sqlite3.
-- Work on a copy of the database when a lecture changes data.

-- C:\> sqlite3 brightwater.db
-- Setup used in the video: .mode table
CREATE VIRTUAL TABLE product_search USING fts5(
  product_name, content='products', content_rowid='product_id');
INSERT INTO product_search(product_search) VALUES ('rebuild');
SELECT COUNT(*) FROM product_search;
SELECT product_name FROM product_search
WHERE product_search MATCH 'copper OR teak'
ORDER BY rank;
SELECT product_name FROM product_search WHERE product_search MATCH 'copper pan';
SELECT product_name FROM product_search WHERE product_search MATCH '"Dutch Oven"';
SELECT product_name FROM product_search WHERE product_search MATCH 'sauce*';
INSERT INTO products (sku, product_name, category_id, unit_price, unit_cost)
VALUES ('BW-13-061', 'Copper Kettle 2qt', 13, 64.99, 29.10);
SELECT product_name FROM product_search WHERE product_search MATCH 'kettle';
INSERT INTO product_search(product_search) VALUES ('rebuild');
SELECT product_name FROM product_search WHERE product_search MATCH 'kettle';
