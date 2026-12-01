-- Oblast 09, lekcija 04: SELF JOIN i CROSS JOIN
-- Teorija: ../../../09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/04_self_joins_and_cross_joins.sql

-- @block Vežba 1: Svaki zaposleni i njegov neposredni rukovodilac
SELECT
    e.employee_id,
    e.first_name || ' ' || e.last_name AS employee,
    e.job_title,
    m.first_name || ' ' || m.last_name AS manager
FROM employees AS e
LEFT JOIN employees AS m
    ON m.employee_id = e.manager_id
ORDER BY e.employee_id
LIMIT 15;

-- LEFT JOIN čuva svih 41 zaposlenog; Grace Okafor nema rukovodioca i prikazuje NULL.

-- @block Vežba 2: Uporedi ukupan broj zaposlenih sa INNER SELF JOIN brojem
SELECT COUNT(*) AS all_employees
FROM employees;

SELECT COUNT(*) AS employees_with_a_manager
FROM employees AS e
INNER JOIN employees AS m
    ON m.employee_id = e.manager_id;

-- Očekivano: 41 ukupno, 40 sa poklapanjem; INNER JOIN izostavlja Grace.

-- @block Vežba 3: Svaka kategorija i neposredni roditelj
SELECT
    c.category_id,
    c.category_name,
    p.category_name AS parent_category
FROM categories AS c
LEFT JOIN categories AS p
    ON p.category_id = c.parent_id
ORDER BY c.category_id;

-- Očekivano: 14 kategorija; vršne kategorije imaju NULL roditelja.

-- @block Vežba 3: Samo vršne kategorije
SELECT
    c.category_id,
    c.category_name
FROM categories AS c
LEFT JOIN categories AS p
    ON p.category_id = c.parent_id
WHERE p.category_id IS NULL
ORDER BY c.category_id;

-- Očekivano: 5 vršnih kategorija.

-- @block Vežba 4: Mreža svih prodavnica i jedinstvenih kanala
SELECT
    s.store_name,
    c.channel
FROM stores AS s
CROSS JOIN (
    SELECT DISTINCT channel
    FROM orders
) AS c
ORDER BY s.store_name, c.channel;

-- Očekivano: 6 prodavnica x 3 kanala = 18 kombinacija.
-- Ovo su moguće kombinacije, ne dokaz prodaje u svakom paru.

-- @block Vežba 5: Poređenje sa ukrštanjem svih porudžbina
SELECT
    (SELECT COUNT(*) FROM stores) AS store_rows,
    (SELECT COUNT(*) FROM orders) AS order_rows,
    (SELECT COUNT(*) FROM stores CROSS JOIN orders) AS combinations_without_distinct;

-- Očekivano: 6 x 3413 = 20478 redova; isti kanali se ponavljaju za svaku porudžbinu.

-- @block Vežba 6: Mreža sa porudžbinama, uključujući kombinacije bez poklapanja
WITH channels AS (
    SELECT DISTINCT channel
    FROM orders
),
store_channel_grid AS (
    SELECT
        s.store_id,
        s.store_name,
        c.channel
    FROM stores AS s
    CROSS JOIN channels AS c
)
SELECT
    g.store_name,
    g.channel,
    COUNT(o.order_id) AS order_count,
    COUNT(*) AS joined_rows
FROM store_channel_grid AS g
LEFT JOIN orders AS o
    ON o.store_id = g.store_id
   AND o.channel = g.channel
GROUP BY g.store_id, g.store_name, g.channel
ORDER BY g.store_name, g.channel;

-- COUNT(o.order_id) je 0 za kombinaciju bez porudžbine; COUNT(*) bi tu bio 1,
-- jer LEFT JOIN zadržava red mreže. U ovoj kopiji Online i Phone porudžbine
-- imaju store_id NULL, pa se ne pripisuju nijednoj prodavnici.
-- Brojevi po kanalu: Online 1360 (bez store_id), Phone 170 (bez store_id),
-- Store 1883 (sa store_id). Ne tumači nule bez razumevanja modela podataka.
