-- Oblast 09, lekcija 03: LEFT, RIGHT i FULL OUTER JOIN
-- Teorija: ../../../09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/03_LEFT_RIGHT_and_FULL_OUTER_JOIN.sql
--
-- RIGHT JOIN i FULL OUTER JOIN zahtevaju SQLite 3.39.0 ili noviji.
-- Proveri sqlite_version() u konekciji koja izvršava ovu skriptu.

-- @block Verzija SQLite-a
SELECT sqlite_version() AS sqlite_version;

-- @block Vežba 1: Proizvodi bez stavki porudžbine (anti-join)
SELECT
    p.product_id,
    p.product_name,
    oi.order_id
FROM products AS p
LEFT JOIN order_items AS oi
    ON oi.product_id = p.product_id
WHERE oi.order_id IS NULL
ORDER BY p.product_id;

-- Očekivano u početnoj kopiji: Picture Frame 8x10 (46) i Soap Dispenser Stone (56).
-- order_id je deo primarnog ključa stavke i zato pouzdan pokazatelj nepoklapanja.
-- Ovaj upit pronalazi proizvode bez order_items redova; ne filtrira status porudžbine.

-- @block Vežba 2: Pogrešno za zahtev "svi kupci" — filter desne strane u WHERE
SELECT
    COUNT(*) AS matched_order_rows,
    COUNT(DISTINCT c.customer_id) AS customers_with_october_orders
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
WHERE o.order_date LIKE '2026-10%';

-- Očekivano: 119 poklopljenih porudžbina, 99 kupaca.
-- WHERE uklanja kupce kod kojih su o.* kolone NULL.

-- @block Vežba 2: Ispravno zadrži sve kupce — uslov porudžbine je u ON
SELECT
    c.customer_id,
    c.first_name,
    o.order_id,
    o.order_date
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date LIKE '2026-10%'
ORDER BY c.customer_id, o.order_id
LIMIT 10;

-- Primer prikazuje prvih 10 redova; redosled je određen kupcem i porudžbinom.

-- @block Vežba 2: Sažetak svih kupaca i oktobarskih poklapanja
SELECT
    COUNT(*) AS result_rows,
    COUNT(DISTINCT c.customer_id) AS all_customers,
    COUNT(o.order_id) AS matched_october_orders,
    COUNT(DISTINCT CASE
        WHEN o.order_id IS NOT NULL THEN c.customer_id
    END) AS customers_with_october_orders,
    SUM(CASE WHEN o.order_id IS NULL THEN 1 ELSE 0 END) AS customers_without_october_orders
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date LIKE '2026-10%';

-- Očekivano: 520 redova, 500 kupaca, 119 porudžbina,
-- 99 kupaca sa poklapanjem i 401 bez oktobarske porudžbine.
-- Više porudžbina jednog kupca daje više rezultujućih redova.

-- @block Vežba 2: Kupci bez oktobarske porudžbine
SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM customers AS c
LEFT JOIN orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date LIKE '2026-10%'
WHERE o.order_id IS NULL
ORDER BY c.customer_id
LIMIT 10;

-- Upit bez LIMIT-a vraća 401 kupca u početnoj kopiji.

-- @block Vežba 3: RIGHT JOIN čuva sve porudžbine
SELECT
    COUNT(*) AS all_orders,
    COUNT(c.customer_id) AS orders_with_matching_customer,
    COUNT(*) - COUNT(c.customer_id) AS orders_without_matching_customer
FROM customers AS c
RIGHT JOIN orders AS o
    ON o.customer_id = c.customer_id;

-- Očekivano: 3413 ukupno, 2941 sa kupcem, 472 bez poklapanja.

-- @block Vežba 3: Isti zahtev preuređen kao orders LEFT JOIN customers
SELECT
    o.order_id,
    c.customer_id,
    c.first_name,
    c.last_name
FROM orders AS o
LEFT JOIN customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;

-- Oba oblika čuvaju redove iz orders; ovde orders je leva strana.

-- @block Vežba 4: FULL OUTER JOIN — samo nepoklopljeni proizvodi/dobavljači
SELECT
    p.product_id,
    p.product_name,
    s.supplier_id,
    s.supplier_name
FROM products AS p
FULL OUTER JOIN suppliers AS s
    ON s.supplier_id = p.supplier_id
WHERE p.product_id IS NULL
   OR s.supplier_id IS NULL
ORDER BY p.product_id, s.supplier_id;

-- Očekivano: proizvod 58, Bath Robe Waffle, bez dobavljača.
-- U početnoj kopiji svaki dobavljač ima proizvod.

-- @block Vežba 5: Sve prodavnice i povezani zaposleni
SELECT
    s.store_id,
    s.store_name,
    e.employee_id,
    e.first_name,
    e.last_name
FROM stores AS s
LEFT JOIN employees AS e
    ON e.store_id = s.store_id
ORDER BY s.store_id, e.employee_id;

-- Očekivano: svih 6 prodavnica i 37 redova povezanih zaposlenih.

-- @block Vežba 5: Prodavnice bez zaposlenih
SELECT
    s.store_id,
    s.store_name
FROM stores AS s
LEFT JOIN employees AS e
    ON e.store_id = s.store_id
WHERE e.employee_id IS NULL
ORDER BY s.store_id;

-- Očekivano: nula redova u početnoj kopiji; sve prodavnice imaju zaposlenog.
