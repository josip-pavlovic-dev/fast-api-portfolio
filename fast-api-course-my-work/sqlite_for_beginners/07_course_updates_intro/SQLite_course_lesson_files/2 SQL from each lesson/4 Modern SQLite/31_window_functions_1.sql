-- SQLite for Beginners - Window functions 1: ROW_NUMBER, RANK and top N per group (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- ROW NUMBER
SELECT product_name, category_id, unit_price,
       ROW_NUMBER() OVER (ORDER BY unit_price DESC) AS rn
FROM products
LIMIT 12;

-- RANK
SELECT product_name, unit_price,
       ROW_NUMBER() OVER (ORDER BY unit_price DESC) AS row_num,
       RANK()       OVER (ORDER BY unit_price DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY unit_price DESC) AS dense
FROM products
LIMIT 15;

-- MISTAKE WHERE WINDOW   (deliberate mistake: this one is wrong on purpose)
SELECT product_name, category_id, unit_price,
       ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY unit_price DESC) AS rn
FROM products
WHERE rn <= 2;

-- FIX TOPN
WITH ranked AS (
  SELECT product_name, category_id, unit_price,
         ROW_NUMBER() OVER (PARTITION BY category_id
                            ORDER BY unit_price DESC) AS rn
  FROM products
)
SELECT * FROM ranked WHERE rn <= 2
ORDER BY category_id, rn;
