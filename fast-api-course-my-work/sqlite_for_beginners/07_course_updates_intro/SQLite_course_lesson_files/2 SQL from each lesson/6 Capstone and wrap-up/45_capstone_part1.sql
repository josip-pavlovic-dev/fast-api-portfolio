-- SQLite for Beginners - Capstone part 1: Brightwater's loyalty programme (queries) (capstone part 1)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- RFM
WITH c AS (
  SELECT o.customer_id,
         COUNT(DISTINCT o.order_id) AS orders,
         ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2) AS spend,
         MAX(o.order_date) AS last_order
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.customer_id IS NOT NULL AND o.status <> 'Cancelled'
  GROUP BY o.customer_id
)
SELECT *, NTILE(4) OVER (ORDER BY spend DESC) AS spend_quartile
FROM c ORDER BY spend DESC LIMIT 15;

-- TIER CHECK
WITH c AS (
  SELECT o.customer_id,
         SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.customer_id IS NOT NULL AND o.status <> 'Cancelled'
  GROUP BY o.customer_id
)
SELECT cu.loyalty_tier,
       COUNT(*) AS customers,
       ROUND(AVG(c.spend), 2) AS avg_spend
FROM c JOIN customers cu ON cu.customer_id = c.customer_id
GROUP BY cu.loyalty_tier
ORDER BY avg_spend DESC;

-- PROPOSED
WITH c AS (
  SELECT o.customer_id,
         SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.customer_id IS NOT NULL AND o.status <> 'Cancelled'
    AND o.order_date >= date('2026-10-31', '-12 months')
  GROUP BY o.customer_id
)
SELECT CASE WHEN spend >= 4000 THEN 'Gold'
            WHEN spend >= 1500 THEN 'Silver'
            ELSE 'Bronze' END AS new_tier,
       COUNT(*) AS customers,
       ROUND(AVG(spend), 2) AS avg_spend
FROM c GROUP BY new_tier ORDER BY avg_spend DESC;

-- VIEW
CREATE VIEW v_loyalty_proposal AS
WITH c AS (
  SELECT o.customer_id,
         SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS spend
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.customer_id IS NOT NULL AND o.status <> 'Cancelled'
    AND o.order_date >= date('2026-10-31', '-12 months')
  GROUP BY o.customer_id
)
SELECT cu.customer_id, cu.first_name, cu.last_name, cu.loyalty_tier AS current_tier,
       CASE WHEN spend >= 4000 THEN 'Gold' WHEN spend >= 1500 THEN 'Silver'
            ELSE 'Bronze' END AS new_tier, ROUND(spend, 2) AS spend
FROM c JOIN customers cu ON cu.customer_id = c.customer_id;
SELECT current_tier, new_tier, COUNT(*) AS customers
FROM v_loyalty_proposal GROUP BY current_tier, new_tier;
