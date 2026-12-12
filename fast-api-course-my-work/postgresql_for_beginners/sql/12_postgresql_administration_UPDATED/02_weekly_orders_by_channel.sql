-- Oblast 12, lekcija 02: broj porudžbina po kanalu.
-- Isti period i status filter kao u sedmodnevnom izveštaju o prodaji.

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
    o.channel,
    COUNT(*) AS order_count
FROM report_window AS rw
JOIN orders AS o
    ON o.order_date >= rw.period_start_date
   AND o.order_date < rw.period_end_exclusive
   AND o.status <> 'Cancelled'
GROUP BY
    rw.period_start_date,
    rw.latest_order_date,
    o.channel
ORDER BY order_count DESC, o.channel;
