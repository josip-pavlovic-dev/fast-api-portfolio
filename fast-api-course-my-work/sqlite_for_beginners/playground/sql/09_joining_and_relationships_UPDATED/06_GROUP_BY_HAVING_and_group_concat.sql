-- Oblast 09, lekcija 06: GROUP BY, HAVING i GROUP_CONCAT
-- Teorija: ../../../09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/06_GROUP_BY_HAVING_and_group_concat.sql
--
-- GROUP_CONCAT(... ORDER BY ...) zahteva SQLite 3.44.0 ili noviji.

-- @block Vežba 1: Broj porudžbina po kanalu
SELECT
    channel,
    COUNT(*) AS order_count
FROM orders
GROUP BY channel
ORDER BY order_count DESC, channel;

-- U brightwater_practice.db: Store 1883, Online 1360, Phone 170 (ukupno 3413).
-- Transkript navodi Store 1083; to se ne slaže sa ovom radnom kopijom.

-- @block Vežba 2: Kupci sa najmanje 12 porudžbina
SELECT
    o.customer_id,
    c.first_name,
    c.last_name,
    COUNT(*) AS order_count
FROM orders AS o
JOIN customers AS c
    ON c.customer_id = o.customer_id
WHERE o.customer_id IS NOT NULL
GROUP BY o.customer_id, c.first_name, c.last_name
HAVING COUNT(*) >= 12
ORDER BY order_count DESC, o.customer_id;

-- Očekivano: 10 kupaca; tri imaju 14 porudžbina, tri imaju 13,
-- a četiri imaju 12.

-- Pogrešan oblik bi bio WHERE COUNT(*) >= 12:
-- WHERE filtrira pojedinačne ulazne redove pre grupisanja.
-- Uslov nad agregatom zato pripada u HAVING.

-- @block Vežba 3: Zaposleni po prodavnici, sa stabilnim redosledom imena
SELECT
    s.store_id,
    s.store_name,
    COUNT(e.employee_id) AS assigned_employee_count,
    GROUP_CONCAT(
        e.first_name,
        ', ' ORDER BY e.last_name, e.first_name, e.employee_id
    ) AS team
FROM stores AS s
LEFT JOIN employees AS e
    ON e.store_id = s.store_id
GROUP BY s.store_id, s.store_name
ORDER BY s.store_id;

-- Očekivano: svih 6 prodavnica; spisak imena je sortiran po prezimenu,
-- zatim imenu i employee_id. Četiri zapisa bez store_id nisu članovi tima.
-- COUNT(e.employee_id) daje 0 za prodavnicu bez zaposlenih; COUNT(*) bi dao 1.

-- @block Vežba 4: Broj porudžbina po svakom statusu
SELECT
    status,
    COUNT(*) AS order_count
FROM orders
GROUP BY status
ORDER BY order_count DESC, status;

-- U ovoj kopiji: Delivered 3097, Cancelled 201, Returned 96,
-- Processing 13, Shipped 6.

-- @block Vežba 4: Samo statusi sa više od 100 porudžbina
SELECT
    status,
    COUNT(*) AS order_count
FROM orders
GROUP BY status
HAVING COUNT(*) > 100
ORDER BY order_count DESC, status;

-- Očekivano: Delivered 3097 i Cancelled 201.
