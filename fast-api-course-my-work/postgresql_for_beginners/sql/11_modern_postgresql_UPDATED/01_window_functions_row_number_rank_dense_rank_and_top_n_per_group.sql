-- Oblast 11, lekcija 01: ROW_NUMBER, RANK, DENSE_RANK i Top-N po grupi
-- Teorija:
--   ../../11_modern_postgresql_UPDATED/01_postgresql_window_functions_row_number_rank_dense_rank_and_top_n_per_group.md
-- SQLAlchemy:
--   ../../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/01_window_functions_row_number_rank_dense_rank_and_top_n_per_group.py
--
-- Svi primeri su read-only i namenjeni bazi brightwater_postgresql_practice
-- na portu 5433. Pokreni pojedinačni blok kroz Run Selected Query ili učitaj
-- fajl preko psql -f nakon što proveriš bazu i port.
-- Ne postoji zaseban CLI .txt fajl: ovaj fajl sadrži običan SQL.

-- @block 1: Globalni redni broj po ceni
SELECT
    product_name,
    category_id,
    unit_price,
    ROW_NUMBER() OVER (
        ORDER BY unit_price DESC, product_id
    ) AS rn
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 12;

-- @block 2: Razlika ROW_NUMBER, RANK i DENSE_RANK kod jednakih cena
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
    ) AS dense_rank
FROM products
ORDER BY unit_price DESC, product_id
LIMIT 15;

-- @block 3: Namerni primer neispravnog filtera; očekivano je da rn nije dostupan
-- u WHERE fazi istog SELECT-a. Izvrši samo ako želiš da vidiš PostgreSQL grešku.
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

-- @block 4: Top dva proizvoda po kategoriji
WITH ranked_products AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category_id,
        c.category_name,
        p.unit_price,
        ROW_NUMBER() OVER (
            PARTITION BY p.category_id
            ORDER BY p.unit_price DESC, p.product_id
        ) AS rn
    FROM products AS p
    JOIN categories AS c
        ON c.category_id = p.category_id
)
SELECT
    category_id,
    category_name,
    product_id,
    product_name,
    unit_price,
    rn
FROM ranked_products
WHERE rn <= 2
ORDER BY category_id, rn;

-- @block 5: Broj kategorija koje imaju proizvode i broj Top-2 redova
WITH ranked_products AS (
    SELECT
        category_id,
        ROW_NUMBER() OVER (
            PARTITION BY category_id
            ORDER BY unit_price DESC, product_id
        ) AS rn
    FROM products
)
SELECT
    COUNT(DISTINCT category_id) AS represented_categories,
    COUNT(*) AS top_two_rows
FROM ranked_products
WHERE rn <= 2;

-- @block 6: Najnovije tri porudžbine po kupcu
WITH ranked_orders AS (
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
FROM ranked_orders
WHERE rn <= 3
ORDER BY customer_id, rn;

-- @block 7: Broj kupaca sa porudžbinama i broj redova u Top-3 rezultatu
WITH ranked_orders AS (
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
    COUNT(DISTINCT customer_id) AS customers_with_orders,
    COUNT(*) AS top_three_rows
FROM ranked_orders
WHERE rn <= 3;
