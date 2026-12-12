-- Oblast 09, lekcija 08: obični i rekurzivni CTE-jevi u PostgreSQL-u
-- Teorija: ../../../09_joining_and_relationships_UPDATED/08_postgresql_common_table_expressions_including_recursive_ctes.md
-- Svi primeri su za čitanje; koristi brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni upit preko Run Selected Query ili učitaj datoteku kroz psql.

-- @block Provera baze i verzije servera
SELECT current_database() AS database_name, version() AS server_version;

-- @block Vežba 1: Prihod po prodavnici pomoću običnog CTE-ja
WITH store_sales AS (
    SELECT
        o.store_id,
        SUM(
            oi.quantity * oi.unit_price * (1 - oi.discount)
        ) AS revenue
    FROM public.orders AS o
    JOIN public.order_items AS oi
        ON oi.order_id = o.order_id
    WHERE o.store_id IS NOT NULL
      AND o.status <> 'Cancelled'
    GROUP BY o.store_id
)
SELECT
    s.store_name,
    ROUND(store_sales.revenue, 2) AS revenue
FROM store_sales
JOIN public.stores AS s
    ON s.store_id = store_sales.store_id
ORDER BY store_sales.revenue DESC, s.store_id;

-- PostgreSQL kopija: Austin 134744.59, Atlanta 114394.11, Denver 109701.61,
-- Boston 88059.98, Portland 77074.26, Chicago 67209.44.
-- SQLite radna kopija vraća 114394.10 za Atlantu zbog REAL naspram NUMERIC.
-- Transkript navodi oko 16200 za Chicago; aktuelne radne kopije vraćaju 67209.44.

-- @block Vežba 2: Rekonstruiši putanju kroz stablo kategorija
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT
        c.category_id,
        c.category_name,
        0
    FROM public.categories AS c
    WHERE c.parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1
    FROM public.categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
SELECT
    category_id,
    path,
    depth
FROM category_tree
ORDER BY path;

-- Očekivano: 14 kategorija; najdublji nivo je 2.

-- @block Vežba 3: Kategorije na dubini 2
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT c.category_id, c.category_name, 0
    FROM public.categories AS c
    WHERE c.parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1
    FROM public.categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
SELECT category_id, path, depth
FROM category_tree
WHERE depth = 2
ORDER BY path;

-- Očekivano: Kitchen > Cookware > Frying Pans i
-- Kitchen > Cookware > Saucepans.

-- @block Vežba 4: PostgreSQL CYCLE klauzula za bezbedan obilazak kategorija
WITH RECURSIVE category_tree(category_id, path, depth) AS (
    SELECT c.category_id, c.category_name, 0
    FROM public.categories AS c
    WHERE c.parent_id IS NULL

    UNION ALL

    SELECT
        c.category_id,
        tree.path || ' > ' || c.category_name,
        tree.depth + 1
    FROM public.categories AS c
    JOIN category_tree AS tree
        ON c.parent_id = tree.category_id
)
CYCLE category_id SET is_cycle USING visited_category_ids
SELECT category_id, path, depth
FROM category_tree
WHERE NOT is_cycle
ORDER BY path;

-- CYCLE označava red koji zatvara ciklus i ne nastavlja njegovo širenje.
-- Ova Brightwater hijerarhija nema cikluse i vraća istih 14 kategorija.

-- @block Vežba 5: Ručna zaštita niza ID-jeva na sintetičkom cikličnom grafu
WITH RECURSIVE edges(source_id, target_id) AS (
    VALUES (1, 2), (2, 3), (3, 1)
),
walk(node_id, visited_ids, path) AS (
    SELECT 1, ARRAY[1], '1'::text

    UNION ALL

    SELECT
        e.target_id,
        array_append(w.visited_ids, e.target_id),
        w.path || ' -> ' || e.target_id::text
    FROM edges AS e
    JOIN walk AS w
        ON e.source_id = w.node_id
    WHERE NOT (e.target_id = ANY(w.visited_ids))
)
SELECT node_id, visited_ids, path
FROM walk
ORDER BY cardinality(visited_ids);

-- Očekivano: 1 -> 2 -> 3; ponovni dolazak do 1 se odbacuje.

-- @block Vežba 6: Broj zaposlenih po nivou hijerarhije
WITH RECURSIVE employee_chain(employee_id, level) AS (
    SELECT e.employee_id, 0
    FROM public.employees AS e
    WHERE e.manager_id IS NULL

    UNION ALL

    SELECT e.employee_id, chain.level + 1
    FROM public.employees AS e
    JOIN employee_chain AS chain
        ON e.manager_id = chain.employee_id
)
SELECT level, COUNT(*) AS employee_count
FROM employee_chain
GROUP BY level
ORDER BY level;

-- Očekivano: nivo 0 = 1, nivo 1 = 2, nivo 2 = 7, nivo 3 = 31.

-- @block Vežba 7: Česti kupci kao imenovani CTE korak
WITH frequent_customers AS (
    SELECT
        o.customer_id,
        COUNT(*) AS order_count
    FROM public.orders AS o
    WHERE o.customer_id IS NOT NULL
    GROUP BY o.customer_id
    HAVING COUNT(*) >= 12
)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    frequent_customers.order_count
FROM frequent_customers
JOIN public.customers AS c
    ON c.customer_id = frequent_customers.customer_id
ORDER BY frequent_customers.order_count DESC, c.customer_id;

-- Očekivano: 10 kupaca.
