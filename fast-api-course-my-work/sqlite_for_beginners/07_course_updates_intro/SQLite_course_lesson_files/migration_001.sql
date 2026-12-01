-- Brightwater migration 001: add customers.new_tier (Gold / Silver / Bronze / NULL)
-- Run with:  sqlite3 brightwater.db ".read migration_001.sql"
.bail on
.print Migration 001: checking schema version...
-- Guard: this migration only runs on version 0
CREATE TEMP TABLE IF NOT EXISTS _guard (v INTEGER, CONSTRAINT "migration 001 already applied" CHECK (v = 0));
INSERT INTO _guard SELECT user_version FROM pragma_user_version;
PRAGMA foreign_keys = OFF;
-- Let the rename in step 5 work even if one of your own views (for example
-- v_customer_orders from the Views lesson) mentions this table. The views keep working,
-- because the rebuilt table has the same name.
PRAGMA legacy_alter_table = ON;
BEGIN;
-- 1. Save the proposed tiers (the view from capstone part 1)
CREATE VIEW IF NOT EXISTS v_loyalty_proposal AS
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
CREATE TEMP TABLE tiers AS SELECT customer_id, new_tier FROM v_loyalty_proposal;
-- 2. Drop the view, because it depends on customers
DROP VIEW v_loyalty_proposal;
-- 3. Create the new table: same columns, plus new_tier with a CHECK rule
CREATE TABLE customers_new (
  customer_id  INTEGER PRIMARY KEY,
  first_name   TEXT NOT NULL,
  last_name    TEXT NOT NULL,
  email        TEXT,
  phone        TEXT,
  city         TEXT,
  state        TEXT,
  joined_on    TEXT NOT NULL,
  loyalty_tier TEXT,
  new_tier     TEXT CHECK (new_tier IN ('Gold', 'Silver', 'Bronze'))
);
-- 4. Copy the data across, filling new_tier
INSERT INTO customers_new
SELECT c.customer_id, c.first_name, c.last_name, c.email, c.phone, c.city, c.state,
       c.joined_on, c.loyalty_tier, t.new_tier
FROM customers c LEFT JOIN temp.tiers t ON t.customer_id = c.customer_id;
-- 5. Swap the tables
DROP TABLE customers;
ALTER TABLE customers_new RENAME TO customers;
-- 6. Recreate the view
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
-- 7. Check nothing is broken (must return no rows)
PRAGMA foreign_key_check;
-- 8. Record the new version and commit
PRAGMA user_version = 1;
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;
.print Migration 001 complete: schema is now version 1.
