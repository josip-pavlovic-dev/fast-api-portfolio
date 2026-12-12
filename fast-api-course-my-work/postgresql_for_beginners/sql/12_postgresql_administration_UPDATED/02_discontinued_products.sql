-- Oblast 12, lekcija 02: read-only pregled obustavljenih proizvoda.

-- @block
SELECT
    product_id,
    sku,
    product_name,
    category_id,
    unit_price
FROM products
WHERE discontinued IS TRUE
ORDER BY product_name, product_id;
