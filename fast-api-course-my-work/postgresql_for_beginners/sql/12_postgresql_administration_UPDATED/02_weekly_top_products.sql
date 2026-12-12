-- Oblast 12, lekcija 02: pet proizvoda sa najviše prodatih jedinica.
-- Sekundarni ključevi u ORDER BY obezbeđuju stabilan redosled kod izjednačenja.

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
    p.product_id,
    p.product_name,
    SUM(oi.quantity) AS units
FROM report_window AS rw
JOIN orders AS o
    ON o.order_date >= rw.period_start_date
   AND o.order_date < rw.period_end_exclusive
   AND o.status <> 'Cancelled'
JOIN order_items AS oi
    ON oi.order_id = o.order_id
JOIN products AS p
    ON p.product_id = oi.product_id
GROUP BY
    rw.period_start_date,
    rw.latest_order_date,
    p.product_id,
    p.product_name
ORDER BY units DESC, p.product_name, p.product_id
LIMIT 5;
