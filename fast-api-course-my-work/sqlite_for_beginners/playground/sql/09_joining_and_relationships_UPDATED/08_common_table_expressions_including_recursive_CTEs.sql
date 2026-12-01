-- Oblast 09, lekcija 08: obični i rekurzivni CTE-jevi
-- Teorija: ../../../09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/08_common_table_expressions_including_recursive_CTEs.sql

-- @block Vežba 1: Prihod po prodavnici (običan CTE)
WITH sales AS (
    SELECT
        o.store_id,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM orders AS o
    JOIN order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id
)
SELECT
    s.store_name,
    ROUND(sales.revenue, 2) AS revenue
FROM sales
JOIN stores AS s
    ON s.store_id = sales.store_id
ORDER BY sales.revenue DESC, s.store_id;

-- Radna kopija: Austin 134744.59, Atlanta 114394.10, Denver 109701.61,
-- Boston 88059.98, Portland 77074.26, Chicago 67209.44.
-- Transkript navodi oko 16200 za Chicago; to ne odgovara ovoj bazi.

-- @block Vežba 2: Rekonstruiši stablo kategorija
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT
        category_id,
        category_name,
        0
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1
    FROM categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
SELECT
    category_id,
    path,
    depth
FROM category_tree
ORDER BY path;

-- Očekivano: 14 kategorija; najdublje su na nivou 2.

-- @block Vežba 3: Kategorije na dubini 2
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT category_id, category_name, 0
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT c.category_id, tree.path || ' > ' || c.category_name, tree.depth + 1
    FROM categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
SELECT category_id, path, depth
FROM category_tree
WHERE depth = 2
ORDER BY path;

-- Očekivano: Kitchen > Cookware > Frying Pans i
-- Kitchen > Cookware > Saucepans.

-- @block Vežba 4: Broj zaposlenih po nivou hijerarhije
WITH RECURSIVE employee_chain(employee_id, level) AS (
    SELECT employee_id, 0
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT e.employee_id, chain.level + 1
    FROM employees AS e
    JOIN employee_chain AS chain
        ON e.manager_id = chain.employee_id
)
SELECT level, COUNT(*) AS employee_count
FROM employee_chain
GROUP BY level
ORDER BY level;

-- Očekivano: nivo 0 = 1, nivo 1 = 2, nivo 2 = 7, nivo 3 = 31.

-- @block Vežba 5: Česti kupci kao CTE
WITH frequent_customers AS (
    SELECT
        customer_id,
        COUNT(*) AS order_count
    FROM orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
    HAVING COUNT(*) >= 12
)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    frequent_customers.order_count
FROM frequent_customers
JOIN customers AS c
    ON c.customer_id = frequent_customers.customer_id
ORDER BY frequent_customers.order_count DESC, c.customer_id;

-- Očekivano: istih 10 kupaca kao u lekciji 06.
