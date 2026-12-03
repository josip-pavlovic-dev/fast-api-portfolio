-- Oblast 11, lekcija 04: Full-text search sa FTS5
-- Teorija:
-- ../../../11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.py
--
-- Pokreni u memorijskoj/probnoj bazi, ne nad radnom Brightwater bazom.
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/04_full_text_search_with_FTS5.sql

-- @block 1: Proveri FTS5 podrsku
SELECT sqlite_compileoption_used('ENABLE_FTS5') AS fts5_available;

-- @block 2: Napravi probne produkne i FTS5 table
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS product_search;

CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL
);

INSERT INTO products (product_id, product_name)
VALUES
    (1, 'Copper Frying Pan'),
    (2, 'Teak Dining Table'),
    (3, 'Dinner Set'),
    (4, 'Copper Saucepan Set'),
    (5, 'Scented Candle');

CREATE VIRTUAL TABLE product_search
USING fts5(
    product_name,
    content='products',
    content_rowid='product_id'
);

-- @block 3: Rebuild indeksa
INSERT INTO product_search(product_search)
VALUES ('rebuild');

SELECT COUNT(*) AS indexed_products
FROM product_search;

-- @block 4: OR pretraga
SELECT product_name
FROM product_search
WHERE product_search MATCH 'copper OR teak'
ORDER BY rank;

-- @block 5: Jedna rec i fraza
SELECT product_name
FROM product_search
WHERE product_search MATCH 'set'
ORDER BY rank;

SELECT product_name
FROM product_search
WHERE product_search MATCH '"Dinner Set"'
ORDER BY rank;

-- @block 6: Prefiks
SELECT product_name
FROM product_search
WHERE product_search MATCH 'copp*'
ORDER BY rank;

-- @block 7: Highlight i snippet
SELECT
    highlight(product_search, 0, '[', ']') AS highlighted,
    snippet(product_search, 0, '[', ']', '...', 12) AS snippet
FROM product_search
WHERE product_search MATCH 'copper';

-- @block 8: Sync triggere
CREATE TRIGGER products_ai
AFTER INSERT ON products
BEGIN
    INSERT INTO product_search(rowid, product_name)
    VALUES (new.product_id, new.product_name);
END;

CREATE TRIGGER products_ad
AFTER DELETE ON products
BEGIN
    INSERT INTO product_search(
        product_search,
        rowid,
        product_name
    )
    VALUES (
        'delete',
        old.product_id,
        old.product_name
    );
END;

CREATE TRIGGER products_au
AFTER UPDATE OF product_name ON products
BEGIN
    INSERT INTO product_search(
        product_search,
        rowid,
        product_name
    )
    VALUES (
        'delete',
        old.product_id,
        old.product_name
    );

    INSERT INTO product_search(rowid, product_name)
    VALUES (
        new.product_id,
        new.product_name
    );
END;

-- @block 9: INSERT sync test
INSERT INTO products(product_id, product_name)
VALUES (6, 'Copper Kettle');

SELECT product_name
FROM product_search
WHERE product_search MATCH 'kettle'
ORDER BY rank;

-- @block 10: UPDATE sync test
UPDATE products
SET product_name = 'Steel Kettle'
WHERE product_id = 6;

SELECT product_name
FROM product_search
WHERE product_search MATCH 'kettle'
ORDER BY rank;

-- @block 11: DELETE sync test
DELETE FROM products
WHERE product_id = 6;

SELECT COUNT(*) AS kettle_matches
FROM product_search
WHERE product_search MATCH 'kettle';

-- @block 12: Rebuild nakon svih izmena
INSERT INTO product_search(product_search)
VALUES ('rebuild');

SELECT COUNT(*) AS indexed_after_rebuild
FROM product_search;
