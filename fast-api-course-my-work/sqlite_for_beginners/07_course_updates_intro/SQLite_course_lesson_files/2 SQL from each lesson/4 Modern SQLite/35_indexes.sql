-- SQLite for Beginners - Indexes and EXPLAIN QUERY PLAN (queries) (indexes)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- PLAN SCAN
EXPLAIN QUERY PLAN
SELECT * FROM orders WHERE customer_id = 250;

-- CREATE INDEX
CREATE INDEX idx_orders_customer ON orders(customer_id);
EXPLAIN QUERY PLAN
SELECT * FROM orders WHERE customer_id = 250;

-- MISTAKE FUNC   (deliberate mistake: this one is wrong on purpose)
CREATE INDEX idx_customers_email ON customers(email);
EXPLAIN QUERY PLAN
SELECT * FROM customers WHERE LOWER(email) = 'leo.adams3@example.com';

-- FIX PLAIN
EXPLAIN QUERY PLAN
SELECT * FROM customers WHERE email = 'leo.adams3@example.com';
