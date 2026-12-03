-- Oblast 11, lekcija 01: ROW_NUMBER, RANK, DENSE_RANK i top-N po grupi
-- Teorija:
-- ../../../11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.py
--
-- Pokreni samo nad Brightwater radnom kopijom u read-only režimu:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/01_window_functions_1_ROW_NUMBER_RANK_and_top_N_per.sql

-- @block 1: Globalni redni broj po ceni
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC, product_id
    ) AS rn
FROM products
ORDER BY rn
LIMIT 12;

-- @block 2: Razlika ROW_NUMBER, RANK i DENSE_RANK
SELECT
    product_name,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC, product_id
    ) AS row_num,
    RANK() OVER (
        ORDER BY unit_price DESC
    ) AS rnk,
    DENSE_RANK() OVER (
        ORDER BY unit_price DESC
    ) AS dense
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 15;

-- @block 3: Namernu grešku demonstriraj odvojeno
-- WHERE u istom SELECT-u ne vidi alias rn iz SELECT liste.
-- Očekivano: misuse of aliased window function rn
-- SELECT
--     product_name,
--     category_id,
--     unit_price,
--     ROW_NUMBER() OVER (
--         PARTITION BY category_id
--         ORDER BY unit_price DESC, product_id
--     ) AS rn
-- FROM products
-- WHERE rn <= 2;

-- @block 4: Top dva proizvoda u svakoj kategoriji
WITH ranked AS (
    SELECT
        product_name,
        category_id,
        unit_price,
        ROW_NUMBER() OVER (
            PARTITION BY category_id
            ORDER BY unit_price DESC, product_id
        ) AS rn
    FROM products
)
SELECT
    category_id,
    product_name,
    unit_price,
    rn
FROM ranked
WHERE rn <= 2
ORDER BY category_id, rn;

-- @block 5: Broj kategorija i broj top-N redova
WITH ranked AS (
    SELECT
        category_id,
        ROW_NUMBER() OVER (
            PARTITION BY category_id
            ORDER BY unit_price DESC, product_id
        ) AS rn
    FROM products
)
SELECT
    COUNT(DISTINCT category_id) AS category_count,
    COUNT(*) AS top_two_rows
FROM ranked
WHERE rn <= 2;

-- @block 6: Najnovije tri porudžbine po kupcu
WITH ranked AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date DESC, order_id DESC
        ) AS rn
    FROM orders
    WHERE customer_id IS NOT NULL
)
SELECT
    customer_id,
    order_id,
    order_date,
    rn
FROM ranked
WHERE rn <= 3
ORDER BY customer_id, rn;

-- @block 7: Broj kupaca sa barem jednom i sa top tri porudžbine
WITH ranked AS (
    SELECT
        customer_id,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date DESC, order_id DESC
        ) AS rn
    FROM orders
    WHERE customer_id IS NOT NULL
)
SELECT
    COUNT(DISTINCT CASE WHEN rn <= 1 THEN customer_id END) AS customers_with_orders,
    COUNT(*) AS top_three_rows
FROM ranked
WHERE rn <= 3;
