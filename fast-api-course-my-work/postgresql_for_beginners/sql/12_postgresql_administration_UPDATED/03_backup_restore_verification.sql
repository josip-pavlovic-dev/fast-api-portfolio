-- Oblast 12, lekcija 03: read-only provera Brightwater izvora ili restore cilja.
-- Pokreni istu skriptu nad izvornom bazom i nad novom restore bazom.
-- Ona ne menja šemu, podatke ni sekvence.

-- @block 1: Identitet baze i restore okruženje
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version') AS server_version;

-- @block 2: Broj redova u Brightwater tabelama u poređenju sa kursnim uzorkom
WITH actual_counts AS (
    SELECT 'categories'::text AS table_name, count(*)::bigint AS actual_rows
    FROM categories
    UNION ALL
    SELECT 'customers', count(*) FROM customers
    UNION ALL
    SELECT 'employees', count(*) FROM employees
    UNION ALL
    SELECT 'order_items', count(*) FROM order_items
    UNION ALL
    SELECT 'orders', count(*) FROM orders
    UNION ALL
    SELECT 'products', count(*) FROM products
    UNION ALL
    SELECT 'stores', count(*) FROM stores
    UNION ALL
    SELECT 'suppliers', count(*) FROM suppliers
),
expected_counts(table_name, expected_rows) AS (
    VALUES
        ('categories'::text, 14::bigint),
        ('customers', 500),
        ('employees', 41),
        ('order_items', 6826),
        ('orders', 3413),
        ('products', 60),
        ('stores', 6),
        ('suppliers', 6)
)
SELECT
    actual_counts.table_name,
    actual_counts.actual_rows,
    expected_counts.expected_rows,
    actual_counts.actual_rows = expected_counts.expected_rows AS matches_course_sample
FROM actual_counts
JOIN expected_counts USING (table_name)
ORDER BY actual_counts.table_name;

-- @block 3: Datumsko sidro uzorka
SELECT MAX(order_date) AS latest_order_date
FROM orders;

-- @block 4: Ograničenja koja nisu označena kao validirana
SELECT
    conrelid::regclass AS table_name,
    conname AS constraint_name,
    contype AS constraint_type
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND contype IN ('c', 'f', 'p', 'u')
  AND NOT convalidated
ORDER BY table_name, constraint_name;
