-- Oblast 13, lekcija 02: Brightwater healthy database handover
-- Teorija:
-- ../../../13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.md
-- CLI:
-- ../../../playground/cli/23_brightwater_healthy_handover.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/13_capstone_and_wrap_up_UPDATED/02_capstone_part_2_hand_over_a_healthy_database.py
--
-- Pokreni samo nad svežom brightwater_handover.db kopijom.
-- Ne pokreći ovaj fajl nad originalnom lesson ili practice bazom.

.bail on
.headers on
.mode column

-- @block 1: Početno stanje
PRAGMA user_version;
PRAGMA integrity_check;
SELECT
    (SELECT COUNT(*) FROM customers) AS customers,
    (SELECT COUNT(*) FROM orders) AS orders,
    (SELECT COUNT(*) FROM order_items) AS order_items;

-- @block 2: Safety backup
VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_before_loyalty.db';

-- @block 3: Health checks
PRAGMA foreign_keys = ON;
PRAGMA foreign_key_check;

-- @block 4: Plan pre indexa
EXPLAIN QUERY PLAN
SELECT o.customer_id,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount))
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.customer_id IS NOT NULL
  AND o.status <> 'Cancelled'
  AND o.order_date >= '2025-10-31'
GROUP BY o.customer_id;

-- @block 5: Loyalty index i stats
CREATE INDEX IF NOT EXISTS idx_orders_cust_date
ON orders(customer_id, order_date);
ANALYZE;
PRAGMA optimize;

-- @block 6: Plan posle indexa
EXPLAIN QUERY PLAN
SELECT o.customer_id,
       SUM(oi.quantity * oi.unit_price * (1 - oi.discount))
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.customer_id IS NOT NULL
  AND o.status <> 'Cancelled'
  AND o.order_date >= '2025-10-31'
GROUP BY o.customer_id;

-- @block 7: Migration guard
CREATE TEMP TABLE IF NOT EXISTS _guard (
    v INTEGER,
    CONSTRAINT "migration 001 already applied"
    CHECK (v = 0)
);
INSERT INTO _guard
SELECT user_version
FROM pragma_user_version;

-- @block 8: Migration1 rebuild
PRAGMA foreign_keys = OFF;
PRAGMA legacy_alter_table = ON;
BEGIN;

CREATE VIEW IF NOT EXISTS v_loyalty_proposal AS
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

CREATE TEMP TABLE tiers AS
SELECT customer_id, new_tier
FROM v_loyalty_proposal;

DROP VIEW v_loyalty_proposal;

CREATE TABLE customers_new (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT,
    phone TEXT,
    city TEXT,
    state TEXT,
    joined_on TEXT NOT NULL,
    loyalty_tier TEXT,
    new_tier TEXT CHECK (
        new_tier IN ('Gold', 'Silver', 'Bronze')
    )
);

INSERT INTO customers_new
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.phone,
    c.city,
    c.state,
    c.joined_on,
    c.loyalty_tier,
    t.new_tier
FROM customers AS c
LEFT JOIN temp.tiers AS t
  ON t.customer_id = c.customer_id;

DROP TABLE customers;
ALTER TABLE customers_new RENAME TO customers;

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

PRAGMA foreign_key_check;
PRAGMA user_version = 1;
COMMIT;

PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;

-- @block 9: Post-migration verification
PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA user_version;
SELECT new_tier, COUNT(*) AS customers
FROM customers
GROUP BY new_tier;
SELECT COUNT(*) AS proposal_rows
FROM v_loyalty_proposal;

-- @block 10: Dated backup posle migracije
VACUUM INTO 'fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_2026_12_03.db';

-- @block 11: Restore test u posebnoj bazi
.open fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_restore_check.db
.restore fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_2026_12_03.db
PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA user_version;
SELECT
    (SELECT COUNT(*) FROM customers) AS customers,
    (SELECT COUNT(*) FROM orders) AS orders,
    (SELECT COUNT(*) FROM order_items) AS order_items,
    (SELECT COUNT(*) FROM v_loyalty_proposal) AS proposal_rows;

-- @block 12: Finalna live kopija i WAL
.open fast-api-course-my-work/sqlite_for_beginners/playground/capstone/13_02/brightwater_handover.db
PRAGMA journal_mode = WAL;
PRAGMA user_version;
