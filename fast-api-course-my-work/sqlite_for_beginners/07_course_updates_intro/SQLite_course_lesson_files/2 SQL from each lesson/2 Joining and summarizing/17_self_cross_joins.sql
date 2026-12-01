-- SQLite for Beginners - Self joins and cross joins (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- SELF
SELECT e.first_name || ' ' || e.last_name AS employee,
       e.job_title,
       m.first_name || ' ' || m.last_name AS manager
FROM employees e
LEFT JOIN employees m ON m.employee_id = e.manager_id
ORDER BY e.employee_id
LIMIT 15;

-- CROSS
SELECT s.store_name, c.channel
FROM stores s
CROSS JOIN (SELECT DISTINCT channel FROM orders) c
ORDER BY s.store_name;
