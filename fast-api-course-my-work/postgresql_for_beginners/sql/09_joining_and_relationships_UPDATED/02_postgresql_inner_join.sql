-- Oblast 09, lekcija 02: INNER JOIN
-- Teorija: ../../09_joining_and_relationships_UPDATED/02_postgresql_inner_join.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi bazu, port i PostgreSQL verziju
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Porudžbine sa imenima kupaca
SELECT
    o.order_id,
    o.order_date,
    c.first_name,
    c.last_name
FROM public.orders AS o
INNER JOIN public.customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;
-- U proveravanoj kopiji prvi redovi počinju porudžbinama 10001-10005.

-- @block Uporedi sve porudžbine, poklapanja i nedostajući customer_id
SELECT COUNT(*) AS all_orders
FROM public.orders;

SELECT COUNT(*) AS orders_with_matching_customer
FROM public.orders AS o
INNER JOIN public.customers AS c
    ON c.customer_id = o.customer_id;

SELECT COUNT(*) AS orders_without_customer_id
FROM public.orders
WHERE customer_id IS NULL;

SELECT COUNT(*) AS orders_with_non_null_customer_id
FROM public.orders
WHERE customer_id IS NOT NULL;
-- U proveravanoj kopiji: 3413 ukupno, 2941 poklapanje i 472 sa NULL customer_id.

-- @block Porudžbina 10500: stavke i nazivi proizvoda
SELECT
    o.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM public.orders AS o
INNER JOIN public.order_items AS oi
    ON oi.order_id = o.order_id
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id
WHERE o.order_id = 10500
ORDER BY oi.line_no;
-- U proveravanoj kopiji: Linen Napkins Set of 4, količina 2, cena 24.00.

-- @block Namerno dvosmislen primer (ne pokreći)
-- Obe tabele imaju unit_price; PostgreSQL bi prijavio:
-- column reference "unit_price" is ambiguous
-- SELECT unit_price
-- FROM public.order_items AS oi
-- INNER JOIN public.products AS p
--     ON p.product_id = oi.product_id;

-- @block Ispravi dvosmislenost izborom cene stavke
SELECT
    oi.order_id,
    p.product_name,
    oi.quantity,
    oi.unit_price
FROM public.order_items AS oi
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id
ORDER BY oi.order_id, oi.line_no
LIMIT 10;
-- oi.unit_price je cena stavke; p.unit_price je kataloška cena.

-- @block Proizvodi i njihove kategorije
SELECT
    p.product_name,
    c.category_name
FROM public.products AS p
INNER JOIN public.categories AS c
    ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name;

-- @block Broj proizvoda sa odgovarajućom kategorijom
SELECT COUNT(*) AS matched_product_rows
FROM public.products AS p
INNER JOIN public.categories AS c
    ON c.category_id = p.category_id;
-- U proveravanoj kopiji: 60 proizvoda.

-- @block Jedna porudžbina može dati više rezultujućih redova
SELECT
    o.order_id,
    oi.line_no,
    p.product_name,
    oi.quantity
FROM public.orders AS o
INNER JOIN public.order_items AS oi
    ON oi.order_id = o.order_id
INNER JOIN public.products AS p
    ON p.product_id = oi.product_id
WHERE o.order_id = 10001
ORDER BY oi.line_no;
-- order_id se ponavlja jer porudžbina 10001 sadrži više stavki.

-- @block NULL se ne poklapa pomoću operatora =
SELECT NULL = NULL AS null_equals_null;
-- Rezultat je NULL, a ne TRUE; zato ovaj par ne zadovoljava uslov INNER JOIN-a.
