-- Oblast 08, lekcija 03: IN, BETWEEN, LIKE i zamene za SQLite GLOB
-- Teorija: ../../08_querying_data_UPDATED/03_postgresql_in_between_like_and_glob.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi ciljnu bazu i port
SELECT current_database() AS database, current_setting('port') AS port;

-- @block IN: prebroj kupce iz tri države
SELECT COUNT(*) AS customers_in_selected_states
FROM public.customers
WHERE state IN ('TX', 'CO', 'GA');
-- U početnoj kopiji: 225.

-- @block IN: raspodela rezultata po državi
SELECT state, COUNT(*) AS customer_count
FROM public.customers
WHERE state IN ('TX', 'CO', 'GA')
GROUP BY state
ORDER BY state;
-- U početnoj kopiji: CO 67, GA 55, TX 103.

-- @block OR: ekvivalentan uslov za istu kolonu
SELECT COUNT(*) AS customers_in_selected_states
FROM public.customers
WHERE state = 'TX'
   OR state = 'CO'
   OR state = 'GA';
-- U početnoj kopiji: 225.

-- @block NOT IN: kupci iz drugih država
SELECT COUNT(*) AS customers_outside_selected_states
FROM public.customers
WHERE state NOT IN ('TX', 'CO', 'GA');
-- U početnoj kopiji: 275.

-- @block NULL u koloni state
SELECT COUNT(*) AS customers_without_state
FROM public.customers
WHERE state IS NULL;
-- U trenutnoj kopiji: 0; kolona je nullable u šemi.

-- @block NULL u listi IN i NOT IN
SELECT
    (3 IN (1, 2, NULL)) IS UNKNOWN AS in_without_match_is_unknown,
    (3 NOT IN (1, 2, NULL)) IS UNKNOWN AS not_in_without_match_is_unknown,
    1 IN (1, 2, NULL) AS in_with_match;
-- Sva tri rezultata su TRUE.

-- @block BETWEEN: broj porudžbina u januaru, obe granice uključene
SELECT COUNT(*) AS january_orders
FROM public.orders
WHERE order_date BETWEEN DATE '2026-01-01' AND DATE '2026-01-31';
-- U trenutnoj kopiji: 148.

-- @block BETWEEN: ekvivalentna donja i gornja granica
SELECT COUNT(*) AS january_orders
FROM public.orders
WHERE order_date >= DATE '2026-01-01'
  AND order_date <= DATE '2026-01-31';
-- U trenutnoj kopiji: 148.

-- @block BETWEEN: porudžbine od 1. do 7. marta
SELECT order_id, order_date
FROM public.orders
WHERE order_date BETWEEN DATE '2026-03-01' AND DATE '2026-03-07'
ORDER BY order_date, order_id
LIMIT 10;
-- Ukupan broj u trenutnoj kopiji: 34.

-- @block BETWEEN i tro-vrednosna logika
SELECT
    5 BETWEEN 10 AND NULL AS false_and_unknown,
    5 BETWEEN 1 AND NULL AS true_and_unknown,
    NULL::integer BETWEEN 1 AND 10 AS null_value;
-- Rezultati: FALSE, NULL (UNKNOWN), NULL (UNKNOWN).

-- @block LIKE: case-sensitive pretraga podniza u Brightwater imenima
SELECT product_id, product_name
FROM public.products
WHERE product_name LIKE '%pan%'
ORDER BY product_id;
-- U trenutnoj kopiji: 3 proizvoda.

-- @block ILIKE: pretraga koja ne razlikuje veličinu slova
SELECT product_id, product_name
FROM public.products
WHERE product_name ILIKE '%pan%'
ORDER BY product_id;
-- U trenutnoj kopiji: 5 proizvoda.

-- @block Donja crta predstavlja tačno jedan znak
SELECT 'BW-07A' LIKE 'BW-07_' AS underscore_matches_one_character;

-- @block Doslovni procent i donja crta u LIKE obrascu
SELECT
    'popust 100%' LIKE '%!%%' ESCAPE '!' AS literal_percent,
    'item_1' LIKE 'item!_1' ESCAPE '!' AS literal_underscore;
-- Oba rezultata su TRUE.

-- @block Zamena za SQLite GLOB '*[Pp]an*'
SELECT product_id, product_name
FROM public.products
WHERE product_name SIMILAR TO '%[Pp]an%'
ORDER BY product_id;
-- U trenutnoj kopiji: 5 proizvoda.

-- @block POSIX regularni izraz, case-insensitive podniz
SELECT product_id, product_name
FROM public.products
WHERE product_name ~* 'pan'
ORDER BY product_id;
-- U trenutnoj kopiji: 5 proizvoda.

-- @block SKU prefiks
SELECT sku, product_name
FROM public.products
WHERE sku LIKE 'BW-07%'
ORDER BY sku;
-- U trenutnoj kopiji: 7 proizvoda.
