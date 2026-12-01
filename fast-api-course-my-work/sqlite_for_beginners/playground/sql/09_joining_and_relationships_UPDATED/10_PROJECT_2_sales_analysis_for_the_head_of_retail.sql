-- Oblast 09, završni projekat: analiza prodaje za direktora maloprodaje
-- Teorija: ../../../09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/10_PROJECT_2_sales_analysis_for_the_head_of_retail.sql

-- @block Projekat 1: Mesečni prihod i broj porudžbina od januara 2025.
SELECT
    strftime('%Y-%m', o.order_date) AS month,
    ROUND(
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue,
    COUNT(DISTINCT o.order_id) AS order_count
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >= '2025-01-01'
GROUP BY strftime('%Y-%m', o.order_date)
ORDER BY month;

-- Očekivano: 22 meseca, od 2025-01 do 2026-10.
-- Decembar 2025: prihod 77564.27; 228 porudžbina.
-- COUNT(DISTINCT order_id) sprečava brojanje stavki umesto porudžbina.

-- @block Projekat 2: Prihod po kategoriji
SELECT
    c.category_id,
    c.category_name,
    ROUND(
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue
FROM order_items AS oi
JOIN products AS p
    ON p.product_id = oi.product_id
JOIN categories AS c
    ON c.category_id = p.category_id
JOIN orders AS o
    ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY c.category_id, c.category_name
ORDER BY revenue DESC, c.category_id;

-- Očekivano: Bedding je prva kategorija sa prihodom 168266.20.
-- Vraćene porudžbine su uključene; otkazane su izostavljene.

-- @block Projekat 3: Udeo svih porudžbina po kanalu
SELECT
    channel,
    COUNT(*) AS order_count,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders),
        1
    ) AS order_share_percent
FROM orders
GROUP BY channel
ORDER BY order_count DESC, channel;

-- Očekivano: Store 1883 (55.2%), Online 1360 (39.8%), Phone 170 (5.0%).
-- Ovaj udeo uključuje sve porudžbine, uključujući otkazane.

-- @block Projekat 4: Prihod po prodavnici i godini (CTE)
WITH store_year_sales AS (
    SELECT
        o.store_id,
        strftime('%Y', o.order_date) AS year,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id, strftime('%Y', o.order_date)
)
SELECT
    s.store_name,
    store_year_sales.year,
    ROUND(store_year_sales.revenue, 2) AS revenue
FROM store_year_sales
JOIN stores AS s
    ON s.store_id = store_year_sales.store_id
ORDER BY store_year_sales.year, s.store_id;

-- Očekivano: 12 redova; 2026. sadrži samo januar–oktobar.
