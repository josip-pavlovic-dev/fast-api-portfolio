-- Oblast 12, lekcija 02: automate a report and run saved SQL scripts
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.md
-- CLI weekly report:
-- ../../../playground/cli/09_weekly_report.txt
-- CLI stock check:
-- ../../../playground/cli/10_stock_check.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.py
--
-- Pokreni samo nad read-only Brightwater radnom kopijom:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/12_DB_administration_looking_after_a_DB_UPDATED/02_automate_a_report_run_saved_sql_scripts.sql
--
-- Skripta samo čita podatke i ne menja Brightwater bazu.

-- @block 1: Najnoviji datum u uzorku
SELECT MAX(order_date) AS latest_order_date
FROM orders;

-- @block 2: Prihod poslednjih 7 Brightwater dana
SELECT
    'Revenue, last 7 days' AS measure,
    ROUND(
        COALESCE(
            SUM(
                oi.quantity
                * oi.unit_price
                * (1 - oi.discount)
            ),
            0
        ),
        2
    ) AS value
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >
      date((SELECT MAX(order_date) FROM orders), '-7 days');

-- @block 3: Porudžbine po kanalu u istom opsegu
SELECT
    channel,
    COUNT(*) AS orders
FROM orders
WHERE order_date >
      date((SELECT MAX(order_date) FROM orders), '-7 days')
GROUP BY channel
ORDER BY orders DESC, channel;

-- @block 4: Top 5 proizvoda po jedinicama
SELECT
    p.product_name,
    SUM(oi.quantity) AS units
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
JOIN products AS p
  ON p.product_id = oi.product_id
WHERE o.status <> 'Cancelled'
  AND o.order_date >
      date((SELECT MAX(order_date) FROM orders), '-7 days')
GROUP BY p.product_name
ORDER BY units DESC, p.product_name
LIMIT 5;

-- @block 5: Broj i lista discontinued proizvoda
SELECT COUNT(*) AS discontinued_products
FROM products
WHERE discontinued = 1;

SELECT
    product_id,
    sku,
    product_name,
    category_id,
    unit_price
FROM products
WHERE discontinued = 1
ORDER BY product_name;

-- @block 6: Live-versus-sample date granice
-- Live baza:
-- WHERE order_date >= date('now', '-6 days')
--   AND order_date < date('now', '+1 day')
-- Brightwater uzorak:
-- WHERE order_date >
--       date((SELECT MAX(order_date) FROM orders), '-7 days')
