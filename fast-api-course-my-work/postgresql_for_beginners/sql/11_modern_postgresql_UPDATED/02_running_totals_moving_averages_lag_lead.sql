-- Oblast 11, lekcija 02: tekući zbirovi, pokretni proseci, LAG i LEAD
-- Teorija:
--   ../../11_modern_postgresql_UPDATED/02_postgresql_running_totals_moving_averages_lag_lead.md
-- SQLAlchemy:
--   ../../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/02_running_totals_moving_averages_lag_lead.py
--
-- Svi primeri su read-only i namenjeni bazi brightwater_postgresql_practice
-- na portu 5433. Pokreni pojedinačni blok kroz Run Selected Query ili učitaj
-- ceo fajl u psql nakon provere baze i porta.
-- Ne postoji zaseban CLI .txt fajl: primeri su običan SQL.

-- @block 1: Mesečni prihod kao ulaz u window funkcije
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue
FROM monthly_revenue
ORDER BY month_start;

-- @block 2: Kumulativni prihod sa eksplicitnim ROWS frame-om
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        SUM(revenue) OVER (
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS running_total
FROM monthly_revenue
ORDER BY month_start;

-- @block 3: Kumulativni prosek i pokretni prosek poslednja tri reda
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS running_average,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY month_start
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS moving_average_3m
FROM monthly_revenue
ORDER BY month_start;

-- @block 4: Podrazumevani RANGE frame uključuje peer redove
WITH events(event_id, event_day, amount) AS (
    VALUES
        (1, DATE '2026-01-01', 10::numeric),
        (2, DATE '2026-01-01', 20::numeric),
        (3, DATE '2026-01-02', 5::numeric)
)
SELECT
    event_id,
    event_day,
    amount,
    SUM(amount) OVER (
        ORDER BY event_day
    ) AS default_range_total,
    SUM(amount) OVER (
        ORDER BY event_day, event_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS explicit_rows_total
FROM events
ORDER BY event_day, event_id;

-- @block 5: Prethodni prihod i procenat promene
WITH monthly_revenue AS (
    SELECT
        date_trunc('month', o.order_date)::date AS month_start,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY date_trunc('month', o.order_date)::date
),
monthly_with_previous AS (
    SELECT
        month_start,
        revenue,
        LAG(revenue) OVER (
            ORDER BY month_start
        ) AS previous_revenue
    FROM monthly_revenue
)
SELECT
    to_char(month_start, 'YYYY-MM') AS month,
    ROUND(revenue, 2) AS revenue,
    ROUND(previous_revenue, 2) AS previous_revenue,
    ROUND(
        (revenue - previous_revenue)
        * 100
        / NULLIF(previous_revenue, 0),
        1
    ) AS growth_pct
FROM monthly_with_previous
ORDER BY month_start;

-- @block 6: Sledeća cena proizvoda 7 u izabranom datumskom opsegu
SELECT
    oi.order_id,
    oi.line_no,
    o.order_date,
    oi.unit_price,
    LEAD(oi.unit_price) OVER (
        ORDER BY o.order_date, oi.order_id, oi.line_no
    ) AS next_price
FROM order_items AS oi
JOIN orders AS o
    ON o.order_id = oi.order_id
WHERE oi.product_id = 7
  AND o.order_date BETWEEN DATE '2026-02-20' AND DATE '2026-03-15'
ORDER BY o.order_date, oi.order_id, oi.line_no;

-- @block 7: Kumulativan broj porudžbina po prodavnici
WITH monthly_store_orders AS (
    SELECT
        store_id,
        date_trunc('month', order_date)::date AS month_start,
        COUNT(*) AS order_count
    FROM orders
    WHERE status <> 'Cancelled'
      AND store_id IS NOT NULL
    GROUP BY
        store_id,
        date_trunc('month', order_date)::date
)
SELECT
    store_id,
    to_char(month_start, 'YYYY-MM') AS month,
    order_count,
    SUM(order_count) OVER (
        PARTITION BY store_id
        ORDER BY month_start
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_order_count
FROM monthly_store_orders
ORDER BY store_id, month_start;
