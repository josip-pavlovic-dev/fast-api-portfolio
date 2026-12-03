-- Oblast 13, lekcija 01: Brightwater loyalty capstone, deo 1
-- Teorija:
-- ../../../13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.md
-- CLI:
-- ../../../playground/cli/22_brightwater_loyalty_capstone.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.py
--
-- Pokreni nad svežom radnom kopijom:
--   sqlite3 fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_01/brightwater_capstone.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/13_capstone_and_wrap_up_UPDATED/01_capstone_part_1_brightwaters_loyalty_programme.sql

.bail on
.headers on
.mode column

-- @block 1: Top 15 kupaca po spendu
WITH c AS (
    SELECT
        o.customer_id,
        COUNT(DISTINCT o.order_id) AS orders,
        ROUND(
            SUM(
                oi.quantity
                * oi.unit_price
                * (1 - oi.discount)
            ),
            2
        ) AS spend,
        MAX(o.order_date) AS last_order
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT
    cu.customer_id,
    cu.first_name,
    cu.last_name,
    c.orders,
    c.spend,
    c.last_order,
    NTILE(4) OVER (
        ORDER BY c.spend DESC
    ) AS spend_quartile
FROM c
JOIN customers AS cu
  ON cu.customer_id = c.customer_id
ORDER BY c.spend DESC
LIMIT 15;

-- @block 2: Trenutni tierovi
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.customer_id
)
SELECT
    COALESCE(cu.loyalty_tier, '(no tier)') AS current_tier,
    COUNT(*) AS customers,
    ROUND(AVG(c.spend), 2) AS avg_spend
FROM c
JOIN customers AS cu
  ON cu.customer_id = c.customer_id
GROUP BY cu.loyalty_tier
ORDER BY avg_spend DESC;

-- @block 3: Predlog tierova za poslednjih 12 meseci
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= date('2026-10-31', '-12 months')
    GROUP BY o.customer_id
)
SELECT
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    COUNT(*) AS customers,
    ROUND(AVG(spend), 2) AS avg_spend
FROM c
GROUP BY new_tier
ORDER BY avg_spend DESC;

-- @block 4: Gold prag 3500
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= date('2026-10-31', '-12 months')
    GROUP BY o.customer_id
)
SELECT
    CASE
        WHEN spend >= 3500 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    COUNT(*) AS customers,
    ROUND(AVG(spend), 2) AS avg_spend
FROM c
GROUP BY new_tier
ORDER BY avg_spend DESC;

-- @block 5: Reusable view
DROP VIEW IF EXISTS v_loyalty_proposal;

CREATE VIEW v_loyalty_proposal AS
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= date('2026-10-31', '-12 months')
    GROUP BY o.customer_id
)
SELECT
    cu.customer_id,
    cu.first_name,
    cu.last_name,
    cu.loyalty_tier AS current_tier,
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    ROUND(spend, 2) AS spend
FROM c
JOIN customers AS cu
  ON cu.customer_id = c.customer_id;

-- @block 6: Prelaz current -> new tier
SELECT
    COALESCE(current_tier, '(no tier)') AS current_tier,
    new_tier,
    COUNT(*) AS customers
FROM v_loyalty_proposal
GROUP BY current_tier, new_tier
ORDER BY current_tier, new_tier;

-- @block 7: Validacija view-a
SELECT
    COUNT(*) AS proposal_rows,
    ROUND(SUM(spend), 2) AS proposal_spend
FROM v_loyalty_proposal;
