-- Oblast 10, lekcija 07: pogledi i okidači
-- Teorija:
-- ../../../10_building_and_changing_data_UPDATED/07_views_and_triggers.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/10_building_and_changing_data_UPDATED/07_views_and_triggers.py
--
-- Pokreni samo u novoj memorijskoj vezi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/10_building_and_changing_data_UPDATED/07_views_and_triggers.sql

-- @block 1: Očisti privremene objekte ako se skripta ponovo učitava
DROP TRIGGER IF EXISTS trg_price_log;
DROP VIEW IF EXISTS v_customer_orders;
DROP VIEW IF EXISTS v_order_totals;
DROP TABLE IF EXISTS temp.price_log;
DROP TABLE IF EXISTS temp.trigger_products;
DROP TABLE IF EXISTS temp.order_items;
DROP TABLE IF EXISTS temp.orders;
DROP TABLE IF EXISTS temp.customers;

-- @block 2: Napravi probne tabele za view
CREATE TEMP TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL
);

CREATE TEMP TABLE orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER,
    order_date TEXT NOT NULL,
    channel TEXT NOT NULL,
    status TEXT NOT NULL
);

CREATE TEMP TABLE order_items (
    item_id INTEGER PRIMARY KEY,
    order_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price REAL NOT NULL,
    discount REAL NOT NULL DEFAULT 0
);

-- @block 3: Unesi probne podatke
INSERT INTO customers (customer_id, first_name, last_name)
VALUES
    (1, 'Ana', 'Anić'),
    (2, 'Mira', 'Mirić'),
    (3, 'Darko', 'Lazić');

INSERT INTO orders (order_id, customer_id, order_date, channel, status)
VALUES
    (1001, 1, '2026-11-10', 'Online', 'Delivered'),
    (1002, 1, '2026-11-12', 'Phone', 'Delivered'),
    (1003, 2, '2026-11-15', 'Store', 'Pending');

INSERT INTO order_items (order_id, quantity, unit_price, discount)
VALUES
    (1001, 2, 50.00, 0.10),
    (1001, 1, 30.00, 0.00),
    (1002, 1, 20.00, 0.00),
    (1003, 3, 10.00, 0.10);

-- @block 4: Pogled za porudžbine i njihove ukupne vrednosti
CREATE TEMP VIEW v_order_totals AS
SELECT
    o.order_id,
    o.order_date,
    o.channel,
    o.status,
    ROUND(
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ),
        2
    ) AS total
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
GROUP BY
    o.order_id,
    o.order_date,
    o.channel,
    o.status;

-- @block 5: Prikaži sve redove iz view-a
SELECT *
FROM v_order_totals
ORDER BY order_id;

-- @block 6: Agregacija nad view-om
SELECT
    channel,
    COUNT(*) AS orders,
    ROUND(AVG(total), 2) AS avg_order
FROM v_order_totals
WHERE status = 'Delivered'
GROUP BY channel
ORDER BY channel;

-- @block 7: Pogled kupaca i njihov broj porudžbina
CREATE TEMP VIEW v_customer_orders AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(o.order_id) AS orders
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name;

-- @block 8: Proveri kupce sa porudžbinama
SELECT customer_id, first_name, last_name, orders
FROM v_customer_orders
WHERE orders > 0
ORDER BY orders DESC, customer_id;

-- @block 9: Napravi probne tabele za trigger
CREATE TEMP TABLE trigger_products (
    product_id INTEGER PRIMARY KEY,
    unit_price REAL
);

CREATE TEMP TABLE price_log (
    product_id INTEGER,
    old_price REAL,
    new_price REAL,
    changed_at TEXT
);

-- @block 10: Napravi trigger i koristi OLD/NEW
CREATE TEMP TRIGGER trg_price_log
AFTER UPDATE OF unit_price ON trigger_products
WHEN OLD.unit_price IS NOT NEW.unit_price
BEGIN
    INSERT INTO price_log (
        product_id,
        old_price,
        new_price,
        changed_at
    )
    VALUES (
        OLD.product_id,
        OLD.unit_price,
        NEW.unit_price,
        datetime('now')
    );
END;

-- @block 11: Dodaj proizvod i izvrši prvu promenu
INSERT INTO trigger_products (product_id, unit_price)
VALUES (1, 39.99);

UPDATE trigger_products
SET unit_price = 42.99
WHERE product_id = 1;

SELECT *
FROM price_log;

-- @block 12: Ponovi istu cenu i proveri da trigger ne dodaje log
UPDATE trigger_products
SET unit_price = 42.99
WHERE product_id = 1;

SELECT COUNT(*) AS log_rows
FROM price_log;

-- @block 13: Demonstriraj INSTEAD OF koncept u samoprovjeri
-- Agregatni view v_order_totals nije direktno updatable.
-- Za pokušaj izmene treba INSTEAD OF trigger i mapiranje na orders/order_items.

-- @block 14: Počisti probne objekte
DROP TRIGGER IF EXISTS trg_price_log;
DROP VIEW IF EXISTS v_customer_orders;
DROP VIEW IF EXISTS v_order_totals;
DROP TABLE IF EXISTS temp.price_log;
DROP TABLE IF EXISTS temp.trigger_products;
DROP TABLE IF EXISTS temp.order_items;
DROP TABLE IF EXISTS temp.orders;
DROP TABLE IF EXISTS temp.customers;
