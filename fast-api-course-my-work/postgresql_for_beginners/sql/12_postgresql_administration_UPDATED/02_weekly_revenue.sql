-- Oblast 12, lekcija 02: sedmodnevna prodaja nakon popusta.
-- Read-only izveštaj za brightwater_postgresql_practice na portu 5433.
-- Datumsko sidro je MAX(order_date), jer je Brightwater kursni uzorak statičan.

-- @block
WITH latest_order AS (
    SELECT MAX(order_date) AS latest_order_date
    FROM orders
),
report_window AS (
    SELECT
        latest_order_date - 6 AS period_start_date,
        latest_order_date AS latest_order_date,
        latest_order_date + 1 AS period_end_exclusive
    FROM latest_order
)
SELECT
    rw.period_start_date,
    rw.latest_order_date AS period_end_date,
    COUNT(DISTINCT o.order_id) AS orders_included,
    COALESCE(
        ROUND(
            SUM(
                oi.quantity
                * oi.unit_price
                * (1 - oi.discount)
            ),
            2
        ),
        0.00::numeric
    ) AS sales_after_discounts
FROM report_window AS rw
LEFT JOIN orders AS o
    ON o.order_date >= rw.period_start_date
   AND o.order_date < rw.period_end_exclusive
   AND o.status <> 'Cancelled'
LEFT JOIN order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY rw.period_start_date, rw.latest_order_date;
