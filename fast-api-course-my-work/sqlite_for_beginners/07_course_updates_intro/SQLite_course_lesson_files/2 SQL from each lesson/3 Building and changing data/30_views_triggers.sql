-- SQLite for Beginners - Views and triggers (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- VIEW
CREATE VIEW v_order_totals AS
SELECT o.order_id, o.order_date, o.channel, o.status,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2) AS total
FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id;

-- USE VIEW
SELECT channel, COUNT(*) AS orders, ROUND(AVG(total), 2) AS avg_order
FROM v_order_totals
WHERE status = 'Delivered'
GROUP BY channel;

-- TRIGGER
CREATE TABLE price_log (product_id INTEGER, old_price REAL, new_price REAL,
                        changed_at TEXT DEFAULT (datetime('now')));
CREATE TRIGGER trg_price_log AFTER UPDATE OF unit_price ON products
BEGIN
  INSERT INTO price_log (product_id, old_price, new_price)
  VALUES (OLD.product_id, OLD.unit_price, NEW.unit_price);
END;

-- FIRE
UPDATE products SET unit_price = 42.99 WHERE product_id = 1;
SELECT * FROM price_log;
