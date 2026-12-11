-- Oblast 09, lekcija 03: LEFT, RIGHT i FULL OUTER JOIN
-- Teorija: ../../09_joining_and_relationships_UPDATED/03_postgresql_left_right_and_full_outer_join.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi bazu, port i PostgreSQL verziju
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Proizvodi i stavke porudžbina — LEFT JOIN čuva proizvode
SELECT
    p.product_id,
    p.product_name,
    oi.order_id,
    oi.line_no
FROM public.products AS p
LEFT JOIN public.order_items AS oi
    ON oi.product_id = p.product_id
ORDER BY p.product_id, oi.order_id, oi.line_no
LIMIT 15;

-- @block Proizvodi bez ijedne stavke porudžbine
SELECT
    p.product_id,
    p.product_name,
    oi.order_id
FROM public.products AS p
LEFT JOIN public.order_items AS oi
    ON oi.product_id = p.product_id
WHERE oi.order_id IS NULL
ORDER BY p.product_id;
-- U proveravanoj kopiji: proizvodi 46 i 56.

-- @block Oktobarske porudžbine i kupci — filter u WHERE-u uklanja kupce bez poklapanja
SELECT
    COUNT(*) AS matching_order_rows,
    COUNT(DISTINCT c.customer_id) AS customers_with_matching_orders
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
WHERE o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01';
-- U proveravanoj kopiji: 119 poklopljenih porudžbina i 99 kupaca.

-- @block Uzorak porudžbina za oktobar sa filterom u WHERE-u
SELECT
    c.customer_id,
    c.first_name,
    o.order_id,
    o.order_date
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
WHERE o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
ORDER BY c.customer_id, o.order_id
LIMIT 10;

-- @block Oktobarske porudžbine — filter u ON-u čuva sve kupce
SELECT
    COUNT(*) AS joined_rows,
    COUNT(DISTINCT c.customer_id) AS distinct_customers,
    COUNT(o.order_id) AS matched_october_orders,
    COUNT(*) FILTER (WHERE o.order_id IS NULL) AS customers_without_october_orders
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date >= DATE '2026-10-01'
   AND o.order_date < DATE '2026-11-01';
-- U proveravanoj kopiji: 520 redova, 500 kupaca, 119 poklapanja i 401 bez oktobarske porudžbine.

-- @block Ukupne oktobarske porudžbine i one koje imaju kupca
SELECT
    COUNT(*) AS october_orders,
    COUNT(*) FILTER (WHERE o.customer_id IS NOT NULL) AS october_orders_with_customer,
    COUNT(*) FILTER (WHERE o.customer_id IS NULL) AS october_orders_without_customer,
    COUNT(DISTINCT o.customer_id) AS customers_with_october_orders
FROM public.orders AS o
WHERE o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01';
-- U proveravanoj kopiji: 135 porudžbina, od kojih se 119 poklapa sa 99 kupaca.

-- @block Kupci bez oktobarske porudžbine — anti-join preko nenullabilnog order_id
SELECT
    c.customer_id,
    c.first_name,
    c.last_name
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
   AND o.order_date >= DATE '2026-10-01'
   AND o.order_date < DATE '2026-11-01'
WHERE o.order_id IS NULL
ORDER BY c.customer_id
LIMIT 10;
-- Broj svih kupaca bez oktobarske porudžbine je 401; LIMIT prikazuje samo uzorak.

-- @block RIGHT JOIN čuva sve porudžbine
SELECT
    COUNT(o.order_id) AS all_orders,
    COUNT(c.customer_id) AS orders_with_matching_customer,
    COUNT(*) FILTER (WHERE c.customer_id IS NULL) AS orders_without_matching_customer
FROM public.customers AS c
RIGHT JOIN public.orders AS o
    ON o.customer_id = c.customer_id;
-- U proveravanoj kopiji: 3413 ukupno, 2941 sa kupcem i 472 bez poklapanja.

-- @block Uzorak porudžbina bez kupca sa desne strane RIGHT JOIN-a
SELECT
    o.order_id,
    o.customer_id AS order_customer_id,
    c.customer_id AS matched_customer_id,
    c.first_name,
    c.last_name
FROM public.customers AS c
RIGHT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL
ORDER BY o.order_id
LIMIT 10;

-- @block Isti izbor redova zapisan kao orders LEFT JOIN customers
SELECT
    o.order_id,
    o.customer_id AS order_customer_id,
    c.customer_id AS matched_customer_id,
    c.first_name,
    c.last_name
FROM public.orders AS o
LEFT JOIN public.customers AS c
    ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;

-- @block FULL OUTER JOIN proizvoda i dobavljača — prikaz uzorka
SELECT
    p.product_id,
    p.product_name,
    s.supplier_id,
    s.supplier_name
FROM public.products AS p
FULL OUTER JOIN public.suppliers AS s
    ON s.supplier_id = p.supplier_id
ORDER BY p.product_id, s.supplier_id
LIMIT 15;

-- @block Nepoklopljeni proizvodi ili dobavljači iz FULL OUTER JOIN-a
SELECT
    p.product_id,
    p.product_name,
    s.supplier_id,
    s.supplier_name
FROM public.products AS p
FULL OUTER JOIN public.suppliers AS s
    ON s.supplier_id = p.supplier_id
WHERE p.product_id IS NULL
   OR s.supplier_id IS NULL
ORDER BY p.product_id, s.supplier_id;
-- U proveravanoj kopiji: proizvod 58 nema dobavljača; svaki dobavljač ima proizvod.

-- @block Sve prodavnice i zaposleni
SELECT
    s.store_id,
    s.store_name,
    e.employee_id,
    e.first_name,
    e.last_name
FROM public.stores AS s
LEFT JOIN public.employees AS e
    ON e.store_id = s.store_id
ORDER BY s.store_id, e.employee_id;
-- U proveravanoj kopiji: 37 redova zaposlenih raspoređenih na svih šest prodavnica.

-- @block Prodavnice bez zaposlenih — prazan rezultat je validan
SELECT
    s.store_id,
    s.store_name
FROM public.stores AS s
LEFT JOIN public.employees AS e
    ON e.store_id = s.store_id
WHERE e.employee_id IS NULL
ORDER BY s.store_id;
-- U proveravanoj kopiji nema prodavnica bez zaposlenih.
