-- SQLite for Beginners - Common table expressions, including recursive CTEs (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- CTE
WITH sales AS (
  SELECT o.store_id,
         SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
  FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.store_id IS NOT NULL AND o.status <> 'Cancelled'
  GROUP BY o.store_id
)
SELECT s.store_name, ROUND(sales.revenue, 2) AS revenue
FROM sales JOIN stores s ON s.store_id = sales.store_id
ORDER BY revenue DESC;

-- RECURSIVE
WITH RECURSIVE tree(category_id, path, depth) AS (
  SELECT category_id, category_name, 0
  FROM categories WHERE parent_id IS NULL
  UNION ALL
  SELECT c.category_id, t.path || ' > ' || c.category_name, t.depth + 1
  FROM categories c JOIN tree t ON c.parent_id = t.category_id
)
SELECT path, depth FROM tree ORDER BY path;

-- ORG CHART
WITH RECURSIVE chain(employee_id, name, lvl) AS (
  SELECT employee_id, first_name || ' ' || last_name, 0
  FROM employees WHERE manager_id IS NULL
  UNION ALL
  SELECT e.employee_id, e.first_name || ' ' || e.last_name, c.lvl + 1
  FROM employees e JOIN chain c ON e.manager_id = c.employee_id
)
SELECT lvl, COUNT(*) AS people FROM chain GROUP BY lvl;
