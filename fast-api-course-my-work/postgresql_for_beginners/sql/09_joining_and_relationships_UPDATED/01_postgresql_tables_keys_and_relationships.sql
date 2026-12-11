-- Oblast 09, lekcija 01: tabele, ključevi i relacije
-- Teorija: ../../09_joining_and_relationships_UPDATED/01_postgresql_tables_keys_and_relationships.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi bazu, port i PostgreSQL verziju
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Pregled kolona, nullable pravila i identity kolona
SELECT
    table_name,
    column_name,
    data_type,
    is_nullable,
    is_identity,
    identity_generation
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('customers', 'orders', 'order_items', 'products', 'stores')
ORDER BY table_name, ordinal_position;

-- @block Primarni i jedinstveni ključevi, uključujući kompozitne
SELECT
    table_name,
    constraint_name,
    constraint_type,
    array_agg(column_name ORDER BY ordinal_position) AS key_columns
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
USING (
    constraint_catalog,
    constraint_schema,
    constraint_name,
    table_catalog,
    table_schema,
    table_name
)
WHERE tc.table_schema = 'public'
  AND tc.table_name IN ('customers', 'orders', 'order_items', 'products')
  AND tc.constraint_type IN ('PRIMARY KEY', 'UNIQUE')
GROUP BY table_name, constraint_name, constraint_type
ORDER BY table_name, constraint_type, constraint_name;
-- order_items_pkey ima kolone (order_id, line_no); products.sku ima UNIQUE ograničenje.

-- @block Definicije stranih ključeva i validacija postojećih redova
SELECT
    conrelid::regclass AS child_table,
    conname AS constraint_name,
    pg_get_constraintdef(oid) AS definition,
    convalidated AS existing_rows_validated
FROM pg_catalog.pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND contype = 'f'
  AND conrelid IN (
      'public.orders'::regclass,
      'public.order_items'::regclass,
      'public.products'::regclass
  )
ORDER BY conrelid::regclass::text, conname;
-- U pripremljenoj kopiji svi ovi FK-ovi imaju convalidated = true.

-- @block Porudžbina 10500: pronađi strane ključeve
SELECT
    order_id,
    customer_id,
    store_id,
    order_date
FROM public.orders
WHERE order_id = 10500;
-- U proveravanoj kopiji: customer_id = 93, store_id = 1.

-- @block Ručno prati FK do kupca pomoću skalarnog podupita
SELECT
    customer_id,
    first_name,
    last_name,
    city
FROM public.customers
WHERE customer_id = (
    SELECT customer_id
    FROM public.orders
    WHERE order_id = 10500
);
-- U proveravanoj kopiji: kupac Chloe Allen iz Austina.

-- @block Ručno prati FK do prodavnice pomoću skalarnog podupita
SELECT
    store_id,
    store_name,
    city
FROM public.stores
WHERE store_id = (
    SELECT store_id
    FROM public.orders
    WHERE order_id = 10004
);
-- U proveravanoj kopiji: Brightwater Denver, store_id = 2.

-- @block Stavke porudžbine i kompozitni ključ (order_id, line_no)
SELECT
    order_id,
    line_no,
    product_id,
    quantity,
    unit_price,
    discount
FROM public.order_items
WHERE order_id = 10500
ORDER BY line_no;
-- U proveravanoj kopiji: red 1 povezuje porudžbinu 10500 sa proizvodom 13.

-- @block Broj porudžbina bez navedenog kupca ili prodavnice
SELECT
    COUNT(*) AS all_orders,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS without_customer,
    COUNT(*) FILTER (WHERE store_id IS NULL) AS without_store
FROM public.orders;
-- U proveravanoj kopiji: 3413, 472 i 1530. Vrednosti zavise od verzije podataka.
