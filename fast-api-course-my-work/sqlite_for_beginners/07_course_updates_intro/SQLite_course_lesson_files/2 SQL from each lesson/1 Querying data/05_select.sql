-- SQLite for Beginners - SELECT: columns, expressions and aliases (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- STAR
SELECT * FROM products;

-- COLUMNS
SELECT product_name, unit_price, unit_cost
FROM products;

-- EXPR ALIAS
SELECT product_name,
       unit_price,
       unit_cost,
       unit_price - unit_cost AS margin,
       ROUND((unit_price - unit_cost) * 100.0 / unit_price, 1) AS margin_pct
FROM products;

-- MISTAKE ALIAS   (deliberate mistake: this one is wrong on purpose)
SELECT product_name,
       unit_price - unit_cost AS margin
FROM products
WHERE margn > 50;

-- FIX ALIAS
SELECT product_name,
       unit_price - unit_cost AS margin
FROM products
WHERE unit_price - unit_cost > 50;
