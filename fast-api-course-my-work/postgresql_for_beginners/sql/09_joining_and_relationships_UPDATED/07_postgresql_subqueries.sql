-- Oblast 09, lekcija 07: podupiti
-- Teorija: ../../../09_joining_and_relationships_UPDATED/07_postgresql_subqueries.md
-- Svi primeri su samo za čitanje; koristi brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni upit preko Run Selected Query ili učitaj fajl kroz psql.

-- @block Provera baze i verzije servera
SELECT current_database() AS database_name, version() AS server_version;

-- @block Vežba 1: Provera aktuelnog proseka cene
SELECT
    COUNT(*) AS product_count,
    SUM(unit_price) AS sum_price,
    AVG(unit_price) AS average_price,
    MIN(unit_price) AS minimum_price,
    MAX(unit_price) AS maximum_price
FROM public.products;

-- U trenutnim SQLite i PostgreSQL radnim kopijama prosek je 96.5145.
-- SQLite teorijski fajl navodi 233.12, što ne odgovara aktuelnim podacima.

-- @block Vežba 2: Proizvodi skuplji od prosečne cene (skalarni podupit)
SELECT
    p.product_id,
    p.product_name,
    p.unit_price
FROM public.products AS p
WHERE p.unit_price > (
    SELECT AVG(p2.unit_price)
    FROM public.products AS p2
)
ORDER BY p.unit_price DESC, p.product_id;

-- Očekivano: 17 proizvoda iznad proseka.

-- @block Vežba 3: Broj kupaca sa bar jednom vraćenom porudžbinom
SELECT COUNT(*) AS returned_customer_count
FROM public.customers AS c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM public.orders AS o
    WHERE o.status = 'Returned'
      AND o.customer_id IS NOT NULL
);

-- Očekivano: 78 kupaca; duplikati ID-jeva unutar podupita ne dupliraju kupce.

-- @block Vežba 3: Prvih 10 kupaca sa vraćenom porudžbinom
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.loyalty_tier
FROM public.customers AS c
WHERE c.customer_id IN (
    SELECT o.customer_id
    FROM public.orders AS o
    WHERE o.status = 'Returned'
      AND o.customer_id IS NOT NULL
)
ORDER BY c.customer_id
LIMIT 10;

-- LIMIT je spolja, pa ograničava prikazane kupce; ORDER BY stabilizuje uzorak.

-- @block Vežba 4: Namerno neispravan poslovni rezultat sa NOT IN i NULL
SELECT COUNT(*) AS not_in_result_count
FROM public.customers AS c
WHERE c.customer_id NOT IN (
    SELECT o.customer_id
    FROM public.orders AS o
);

-- Očekivani rezultat je 0 zbog NULL vrednosti u orders.customer_id.

-- @block Vežba 4: Kupci bez ijedne porudžbine pomoću NOT EXISTS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM public.customers AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM public.orders AS o
    WHERE o.customer_id = c.customer_id
)
ORDER BY c.customer_id;

-- Očekivano: Nora Young, Amelia Martin, Carlos Garcia i Zoe Wright.

-- @block Vežba 5: Skalarni korelisani podupit u SELECT listi
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    (
        SELECT COUNT(*)
        FROM public.orders AS o
        WHERE o.customer_id = c.customer_id
    ) AS order_count
FROM public.customers AS c
ORDER BY c.customer_id
LIMIT 5;

-- Unutrašnji upit koristi customer_id spoljnog reda; LIMIT se odnosi na kupce.

-- @block Vežba 6: Prosečan broj porudžbina po kupcu (izvedena tabela)
SELECT
    ROUND(AVG(per_customer.order_count), 3) AS average_orders_per_customer,
    COUNT(*) AS customers_count
FROM (
    SELECT
        o.customer_id,
        COUNT(*) AS order_count
    FROM public.orders AS o
    WHERE o.customer_id IS NOT NULL
    GROUP BY o.customer_id
) AS per_customer;

-- Očekivano: prosek 5.929 za 496 kupaca; porudžbine bez kupca su izostavljene.

-- @block Vežba 7: Proizvodi koji se ne pojavljuju ni u jednoj stavci porudžbine
SELECT
    p.product_id,
    p.product_name
FROM public.products AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM public.order_items AS oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.product_id;

-- Očekivano: Picture Frame 8x10 i Soap Dispenser Stone.

-- @block Vežba 8: Svi najskuplji proizvodi po kategoriji
SELECT
    c.category_id,
    c.category_name,
    p.product_id,
    p.product_name,
    p.unit_price
FROM (
    SELECT
        p2.category_id,
        MAX(p2.unit_price) AS max_price
    FROM public.products AS p2
    GROUP BY p2.category_id
) AS maxima
JOIN public.products AS p
    ON p.category_id = maxima.category_id
   AND p.unit_price = maxima.max_price
JOIN public.categories AS c
    ON c.category_id = maxima.category_id
ORDER BY c.category_id, p.product_id;

-- Očekivano: 13 kategorija sa proizvodima; Kitchen je prazna.
-- Ako više proizvoda deli maksimum, upit vraća sve izjednačene proizvode.
