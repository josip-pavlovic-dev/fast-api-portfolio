-- SQLite for Beginners - GROUP BY, HAVING and group_concat (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- GROUP
SELECT channel, COUNT(*) AS orders
FROM orders
GROUP BY channel
ORDER BY orders DESC;

-- MISTAKE WHERE AGG   (deliberate mistake: this one is wrong on purpose)
SELECT customer_id, COUNT(*) AS orders
FROM orders
WHERE COUNT(*) >= 12
GROUP BY customer_id;

-- FIX HAVING
SELECT customer_id, COUNT(*) AS orders
FROM orders
WHERE customer_id IS NOT NULL
GROUP BY customer_id
HAVING COUNT(*) >= 12
ORDER BY orders DESC;

-- GROUP CONCAT
SELECT s.store_name,
       group_concat(e.first_name, ', ') AS team
FROM stores s
JOIN employees e ON e.store_id = s.store_id
GROUP BY s.store_name;
