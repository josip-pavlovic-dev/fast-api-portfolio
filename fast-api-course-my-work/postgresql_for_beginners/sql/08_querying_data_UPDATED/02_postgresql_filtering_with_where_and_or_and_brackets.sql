-- Oblast 08, lekcija 02: WHERE, AND, OR i zagrade
-- Teorija: ../../08_querying_data_UPDATED/02_postgresql_filtering_with_where_and_or_and_brackets.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Vraćene porudžbine (uzorak)
SELECT order_id, channel, order_date, status
FROM public.orders
WHERE status = 'Returned'
ORDER BY order_id
LIMIT 10;

-- @block Prebroj vraćene porudžbine
SELECT COUNT(*) AS returned_orders
FROM public.orders
WHERE status = 'Returned';
-- U početnoj kopiji: 96.

-- @block AND: vraćene online porudžbine
SELECT order_id, channel, order_date, status
FROM public.orders
WHERE status = 'Returned'
  AND channel = 'Online'
ORDER BY order_id
LIMIT 10;

-- @block OR: vraćene ili otkazane porudžbine
SELECT order_id, channel, store_id, status
FROM public.orders
WHERE status = 'Returned'
   OR status = 'Cancelled'
ORDER BY order_id
LIMIT 20;

-- @block Prioritet operatora: sintaksno ispravno, ali pogrešno grupisano za Austin
SELECT COUNT(*) AS unparenthesized_result
FROM public.orders
WHERE status = 'Returned'
   OR status = 'Cancelled' AND store_id = 1;
-- U početnoj kopiji: 117.

-- @block Zagrade primenjuju uslov prodavnice na oba statusa
SELECT order_id, store_id, status
FROM public.orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1
ORDER BY order_id;
-- U početnoj kopiji: 32 reda, svi za Brightwater Austin.

-- @block Prebroj pravilno grupisane Austin porudžbine
SELECT COUNT(*) AS austin_returned_or_cancelled
FROM public.orders
WHERE (status = 'Returned' OR status = 'Cancelled')
  AND store_id = 1;

-- @block Poređenje ne uključuje NULL
SELECT COUNT(*) AS another_store
FROM public.orders
WHERE store_id <> 1;
-- U početnoj kopiji: 1475.

-- @block Uključi i porudžbine bez dodeljene prodavnice
SELECT order_id, store_id, channel, status
FROM public.orders
WHERE store_id <> 1
   OR store_id IS NULL
ORDER BY order_id
LIMIT 10;

-- @block Prebroj druge prodavnice i nedostajuću prodavnicu
SELECT COUNT(*) AS another_store_or_no_store
FROM public.orders
WHERE store_id <> 1
   OR store_id IS NULL;
-- U početnoj kopiji: 3005 (1475 sa drugom prodavnicom i 1530 sa NULL).

-- @block Phone AND (Cancelled OR Returned)
SELECT order_id, channel, status
FROM public.orders
WHERE channel = 'Phone'
  AND (status = 'Cancelled' OR status = 'Returned')
ORDER BY order_id;
-- U početnoj kopiji: 18 redova.
