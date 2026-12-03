-- Oblast 11, lekcija 02: kumulativni ukupci, pokretni proseci, LAG i LEAD
-- Teorija:
-- ../../../11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.py
--
-- Pokreni samo nad Brightwater radnom kopijom u read-only režimu:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/02_window_functions_2_running_totals_moving_averages.sql

-- @block 1: Monthly revenue CTE
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue
FROM m
ORDER BY month;

-- @block 2: Running total
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        SUM(revenue) OVER (
            ORDER BY month
        ),
        2
    ) AS running_total
FROM m
ORDER BY month;

-- @block 3: Trocmesecni pokretni prosek
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS moving_avg_3m
FROM m
ORDER BY month;

-- @block 4: Poredi bez frame-a i sa frame-om
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        AVG(revenue) OVER (ORDER BY month),
        2
    ) AS running_average,
    ROUND(
        AVG(revenue) OVER (
            ORDER BY month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS moving_average_3m
FROM m
ORDER BY month;

-- @block 5: LAG i procentualna promena
WITH m AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY strftime('%Y-%m', o.order_date)
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        LAG(revenue) OVER (ORDER BY month),
        2
    ) AS prev_month,
    ROUND(
        (
            revenue
            - LAG(revenue) OVER (ORDER BY month)
        )
        * 100.0
        / NULLIF(
            LAG(revenue) OVER (ORDER BY month),
            0
        ),
        1
    ) AS growth_pct
FROM m
ORDER BY month;

-- @block 6: LEAD primer price 7
SELECT
    oi.order_id,
    o.order_date,
    oi.unit_price,
    LEAD(oi.unit_price) OVER (
        ORDER BY o.order_date, oi.order_id
    ) AS next_price
FROM order_items AS oi
JOIN orders AS o
    ON o.order_id = oi.order_id
WHERE oi.product_id = 7
  AND o.order_date BETWEEN '2026-02-20' AND '2026-03-15'
ORDER BY o.order_date, oi.order_id;

-- @block 7: Running total porudzbina po prodavnici
WITH monthly_store AS (
    SELECT
        o.store_id,
        strftime('%Y-%m', o.order_date) AS month,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM orders AS o
    WHERE o.status <> 'Cancelled'
      AND o.store_id IS NOT NULL
    GROUP BY o.store_id, strftime('%Y-%m', o.order_date)
)
SELECT
    store_id,
    month,
    order_count,
    SUM(order_count) OVER (
        PARTITION BY store_id
        ORDER BY month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_order_count
FROM monthly_store
ORDER BY store_id, month;
