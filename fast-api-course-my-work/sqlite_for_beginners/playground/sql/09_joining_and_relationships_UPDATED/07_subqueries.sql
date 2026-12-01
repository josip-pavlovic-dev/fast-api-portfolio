-- Oblast 09, lekcija 07: podupiti
-- Teorija: ../../../09_joining_and_relationships_UPDATED/07_subqueries.md
-- Svi primeri su za čitanje. Koristi brightwater_practice.db read-only.
-- Ne pokreći nad originalom.
--
-- SQLite CLI iz root-a repozitorijuma:
--   sqlite3 -readonly fast-api-course-my-work/sqlite_for_beginners/playground/databases/brightwater_practice.db
-- Zatim u CLI promptu:
--   .read fast-api-course-my-work/sqlite_for_beginners/playground/sql/09_joining_and_relationships_UPDATED/07_subqueries.sql

-- @block Vežba 1: Proizvodi skuplji od prosečne cene (skalarni podupit)
SELECT
    product_id,
    product_name,
    unit_price
FROM products
WHERE unit_price > (
    SELECT AVG(unit_price)
    FROM products
)
ORDER BY unit_price DESC, product_id;

-- Očekivano: 17 proizvoda. Prosek je približno 233.12.

-- @block Vežba 2: Broj kupaca koji su imali vraćenu porudžbinu
SELECT COUNT(*) AS returned_customer_count
FROM customers AS c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM orders AS o
    WHERE o.status = 'Returned'
      AND o.customer_id IS NOT NULL
);

-- Očekivano: 78 kupaca. Duplikati ID-jeva u podupitu ne dupliraju spoljne redove.

-- @block Vežba 2: Prvih 10 kupaca sa vraćenom porudžbinom (podupit sa IN)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.loyalty_tier
FROM customers AS c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM orders AS o
    WHERE o.status = 'Returned'
      AND o.customer_id IS NOT NULL
)
ORDER BY c.customer_id
LIMIT 10;

-- LIMIT je spolja, pa ograničava prikazane kupce; ORDER BY pravi uzorak stabilnim.

-- @block Vežba 3: Namerno pogrešan anti-upit sa NOT IN
SELECT COUNT(*) AS not_in_result_count
FROM customers AS c
WHERE c.customer_id NOT IN (
    SELECT o.customer_id
    FROM orders AS o
);

-- Očekivano pogrešan rezultat: 0. Podupit sadrži NULL customer_id vrednosti.

-- @block Vežba 3: Kupci bez ijedne porudžbine (korelisani NOT EXISTS)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM customers AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM orders AS o
    WHERE o.customer_id = c.customer_id
)
ORDER BY c.customer_id;

-- Očekivano: Nora Young, Amelia Martin, Carlos Garcia i Zoe Wright.

-- @block Vežba 4: Prosečan broj porudžbina po kupcu (izvedena tabela)
SELECT
    ROUND(AVG(per_customer.order_count), 3) AS average_orders_per_customer,
    COUNT(*) AS customers_count
FROM (
    SELECT
        customer_id,
        COUNT(*) AS order_count
    FROM orders
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
) AS per_customer;

-- Očekivano: prosek 5.929 za 496 kupaca. Porudžbine bez customer_id nisu kupci.

-- @block Vežba 5: Proizvodi koji se ne pojavljuju ni u jednoj stavci porudžbine
SELECT
    p.product_id,
    p.product_name
FROM products AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items AS oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.product_id;

-- Očekivano: Picture Frame 8x10 i Soap Dispenser Stone.

-- @block Vežba 6: Najskuplji proizvod ili proizvodi po kategoriji
SELECT
    c.category_id,
    c.category_name,
    p.product_id,
    p.product_name,
    p.unit_price
FROM (
    SELECT
        category_id,
        MAX(unit_price) AS max_price
    FROM products
    GROUP BY category_id
) AS maxima
JOIN products AS p
    ON p.category_id = maxima.category_id
   AND p.unit_price = maxima.max_price
JOIN categories AS c
    ON c.category_id = maxima.category_id
ORDER BY c.category_id, p.product_id;

-- Očekivano: 13 kategorija sa proizvodima. Kategorija Kitchen je prazna.
-- Ako više proizvoda deli maksimum, upit vraća sve izjednačene proizvode.
