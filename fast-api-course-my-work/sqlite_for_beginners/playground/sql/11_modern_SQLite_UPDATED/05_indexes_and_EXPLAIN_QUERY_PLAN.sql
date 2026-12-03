-- Oblast 11, lekcija 05: Indexes i EXPLAIN QUERY PLAN
-- Teorija:
-- ../../../11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.md
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.py
--
-- Pokreni iz korena repozitorijuma u memorijskoj bazi:
--   sqlite3 :memory:
-- Zatim:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/11_modern_SQLite_UPDATED/05_indexes_and_EXPLAIN_QUERY_PLAN.sql
--
-- Skripta kopira customers i orders iz read-only Brightwater radne kopije u main memorijske tabele.
-- Ne koristi i ne menja brightwater_practice.db.

-- @block 1: Proveri read-only izvor i napravi memorijske kopije
ATTACH DATABASE 'file:fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db?mode=ro'
AS brightwater_source;

DROP TABLE IF EXISTS main.orders;
DROP TABLE IF EXISTS main.customers;

CREATE TABLE main.customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT,
    phone TEXT,
    city TEXT,
    state TEXT,
    joined_on TEXT NOT NULL,
    loyalty_tier TEXT
);

INSERT INTO main.customers
SELECT * FROM brightwater_source.customers;

CREATE TABLE main.orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER,
    store_id INTEGER,
    channel TEXT NOT NULL,
    order_date TEXT NOT NULL,
    status TEXT NOT NULL,
    shipped_date TEXT
);

INSERT INTO main.orders
SELECT * FROM brightwater_source.orders;

DETACH DATABASE brightwater_source;

SELECT COUNT(*) AS customer_count FROM main.customers;
SELECT COUNT(*) AS order_count FROM main.orders;

-- @block 2: customer_id plan pre indeksa
EXPLAIN QUERY PLAN
SELECT *
FROM main.orders
WHERE customer_id = 250;

SELECT COUNT(*) AS customer_250_orders
FROM main.orders
WHERE customer_id = 250;

-- @block 3: Indeks za customer_id
CREATE INDEX IF NOT EXISTS idx_orders_customer
ON orders(customer_id);

EXPLAIN QUERY PLAN
SELECT *
FROM main.orders
WHERE customer_id = 250;

-- @block 4: Direct email plan
EXPLAIN QUERY PLAN
SELECT *
FROM main.customers
WHERE email = 'leo.adams3@example.com';

SELECT COUNT(*) AS leo_matches
FROM main.customers
WHERE email = 'leo.adams3@example.com';

-- @block 5: Obican email indeks i LOWER proba
CREATE INDEX IF NOT EXISTS idx_customers_email
ON customers(email);

EXPLAIN QUERY PLAN
SELECT *
FROM main.customers
WHERE email = 'leo.adams3@example.com';

EXPLAIN QUERY PLAN
SELECT *
FROM main.customers
WHERE LOWER(email) = 'leo.adams3@example.com';

-- @block 6: Expression index za LOWER(email)
CREATE INDEX IF NOT EXISTS idx_customers_email_lower
ON customers(LOWER(email));

EXPLAIN QUERY PLAN
SELECT *
FROM main.customers
WHERE LOWER(email) = 'leo.adams3@example.com';

-- @block 7: Plan opsega datuma pre indeksa
DROP INDEX IF EXISTS idx_orders_order_date;

EXPLAIN QUERY PLAN
SELECT *
FROM main.orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';

SELECT COUNT(*) AS january_2026_orders
FROM main.orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';

-- @block 8: Index za order_date i poluotvoren opseg
CREATE INDEX IF NOT EXISTS idx_orders_order_date
ON orders(order_date);

EXPLAIN QUERY PLAN
SELECT *
FROM main.orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';

-- @block 9: Funkcija na datumu ne koristi isti indeks
EXPLAIN QUERY PLAN
SELECT *
FROM main.orders
WHERE strftime('%Y-%m', order_date) = '2026-01';

-- @block 10: Slozeni indeks customer_id + order_date
CREATE INDEX IF NOT EXISTS idx_orders_customer_date
ON orders(customer_id, order_date);

EXPLAIN QUERY PLAN
SELECT *
FROM main.orders
WHERE customer_id = 250
ORDER BY order_date;

EXPLAIN QUERY PLAN
SELECT *
FROM main.orders
WHERE order_date >= '2026-01-01'
  AND order_date < '2026-02-01';

-- @block 11: Pokrivajuci primer
CREATE INDEX IF NOT EXISTS idx_orders_customer_status
ON orders(customer_id, status);

EXPLAIN QUERY PLAN
SELECT status
FROM main.orders
WHERE customer_id = 250;

-- @block 12: Pokazi indekse u memorijskoj kopiji
SELECT
    name,
    tbl_name,
    sql
FROM main.sqlite_schema
WHERE type = 'index'
  AND sql IS NOT NULL
ORDER BY tbl_name, name;
