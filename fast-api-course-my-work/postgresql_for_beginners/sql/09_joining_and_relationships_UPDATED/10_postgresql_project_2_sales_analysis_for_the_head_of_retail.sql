-- Oblast 09, projekat 2: analiza prodaje za rukovodioca maloprodaje
-- Teorija: ../../09_joining_and_relationships_UPDATED/10_postgresql_project_2_sales_analysis_for_the_head_of_retail.md
-- Samo read-only upiti za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj ga preko psql \i.

-- @block Potvrdi bazu, port i PostgreSQL verziju
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Mesečni prihod i broj porudžbina od januara 2025.
SELECT
    to_char(date_trunc('month', o.order_date), 'YYYY-MM') AS month,
    round(
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue,
    count(DISTINCT o.order_id) AS order_count
FROM public.orders AS o
JOIN public.order_items AS oi
    ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >= DATE '2025-01-01'
GROUP BY date_trunc('month', o.order_date)
ORDER BY date_trunc('month', o.order_date);
-- Očekivano: 22 meseca, od 2025-01 do 2026-10.
-- 2025-12: prihod 77564.27 i 228 porudžbina.
-- COUNT(DISTINCT) broji porudžbine, a SUM sabira sve njihove stavke.

-- @block Prihod po kategoriji proizvoda
SELECT
    c.category_id,
    c.category_name,
    round(
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue
FROM public.order_items AS oi
JOIN public.products AS p
    ON p.product_id = oi.product_id
JOIN public.categories AS c
    ON c.category_id = p.category_id
JOIN public.orders AS o
    ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY c.category_id, c.category_name
ORDER BY revenue DESC, c.category_id;
-- Očekivano: 13 kategorija sa stavkama prihoda.
-- Bedding je prva sa 168266.20; Returned porudžbine ostaju uključene.

-- @block Udeo svih porudžbina po kanalu
SELECT
    o.channel,
    count(*) AS order_count,
    round(
        count(*)::numeric * 100
        / (SELECT count(*) FROM public.orders),
        1
    ) AS order_share_percent
FROM public.orders AS o
GROUP BY o.channel
ORDER BY order_count DESC, o.channel;
-- Očekivano: Store 1883 (55.2%), Online 1360 (39.8%), Phone 170 (5.0%).
-- Udeo uključuje sve porudžbine, uključujući status Cancelled.

-- @block Godišnji sažetak za poruku rukovodiocu
SELECT
    extract(year FROM o.order_date)::integer AS year,
    min(o.order_date) AS first_order_date,
    max(o.order_date) AS last_order_date,
    round(
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)),
        2
    ) AS revenue,
    count(DISTINCT o.order_id) AS order_count
FROM public.orders AS o
JOIN public.order_items AS oi
    ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >= DATE '2025-01-01'
GROUP BY extract(year FROM o.order_date)::integer
ORDER BY year;
-- Očekivano: 2025 = 626570.54; 2026 do 2026-10-31 = 442467.68.

-- @block Prihod po prodavnici i godini pomoću CTE-ja
WITH store_year_sales AS (
    SELECT
        o.store_id,
        extract(year FROM o.order_date)::integer AS year,
        sum(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM public.orders AS o
    JOIN public.order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id, extract(year FROM o.order_date)::integer
)
SELECT
    s.store_name,
    store_year_sales.year,
    round(store_year_sales.revenue, 2) AS revenue
FROM store_year_sales
JOIN public.stores AS s
    ON s.store_id = store_year_sales.store_id
ORDER BY store_year_sales.year, s.store_id;
-- Očekivano: 12 redova; 2026. prikazuje samo januar–oktobar.
