-- Oblast 08, lekcija 05: ORDER BY, LIMIT, OFFSET i DISTINCT
-- Teorija: ../../08_querying_data_UPDATED/05_postgresql_order_by_limit_offset_and_distinct.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi ciljnu bazu i port
SELECT current_database() AS database, current_setting('port') AS port;

-- @block LIMIT bez ORDER BY ne bira najskuplje proizvode
SELECT product_id, product_name, unit_price
FROM public.products
LIMIT 5;
-- Redosled i izbor redova nisu garantovani bez ORDER BY.

-- @block Stabilno sortiranje i pet najskupljih proizvoda
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
-- Trenutni rezultat: cene 899.00, 399.00, 349.00, 249.00 i 249.00.

-- @block Standardni SQL oblik FETCH FIRST
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price DESC, product_id ASC
FETCH FIRST 5 ROWS ONLY;

-- @block Druga stranica: preskoči prvih pet uređenih redova
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5 OFFSET 5;

-- @block Treća stranica od po pet proizvoda
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price DESC, product_id ASC
LIMIT 5 OFFSET 10;

-- @block Keyset nastavak posle poslednjeg proizvoda prve stranice
SELECT product_id, product_name, unit_price
FROM public.products
WHERE unit_price < 249.00
   OR (unit_price = 249.00 AND product_id > 51)
ORDER BY unit_price DESC, product_id ASC
LIMIT 5;
-- U aplikaciji 249.00 i 51 dolaze kao vezani parametri iz prethodne stranice.

-- @block Više kriterijuma sa NULL mestom zadatim eksplicitno
SELECT customer_id, state, city
FROM public.customers
ORDER BY state ASC, city ASC NULLS LAST, customer_id ASC
LIMIT 10;

-- @block PostgreSQL DESC podrazumevano stavlja NULL vrednosti prve
SELECT customer_id, city, city IS NULL AS city_is_missing
FROM public.customers
ORDER BY city DESC
LIMIT 5;

-- @block Eksplicitno stavi NULL vrednosti na kraj opadajućeg sortiranja
SELECT customer_id, city, city IS NULL AS city_is_missing
FROM public.customers
ORDER BY city DESC NULLS LAST, customer_id ASC
LIMIT 5;

-- @block Različite države kupaca
SELECT DISTINCT state
FROM public.customers
ORDER BY state ASC;
-- U trenutnoj kopiji: 10 različitih kodova države.

-- @block DISTINCT nad kombinacijom države i grada
SELECT DISTINCT state, city
FROM public.customers
ORDER BY state ASC, city ASC NULLS LAST;

-- @block DISTINCT city može vratiti jedan NULL
SELECT DISTINCT city
FROM public.customers
ORDER BY city ASC NULLS FIRST;
-- U trenutnoj kopiji: 16 poznatih gradova i jedan NULL rezultat.

-- @block COUNT(DISTINCT) preskače NULL
SELECT
    COUNT(DISTINCT city) AS known_distinct_cities,
    COUNT(*) FILTER (WHERE city IS NULL) AS customers_without_city,
    COUNT(*) AS all_customers
FROM public.customers;
-- U trenutnoj kopiji: 16 poznatih gradova, 12 kupaca bez grada, 500 kupaca.

-- @block PostgreSQL DISTINCT ON bira najskuplji proizvod po kategoriji
SELECT DISTINCT ON (category_id)
       category_id, product_id, product_name, unit_price
FROM public.products
ORDER BY category_id, unit_price DESC, product_id ASC;
-- Trenutni rezultat ima 13 kategorija koje sadrže proizvode.

-- @block Deset najjeftinijih proizvoda
SELECT product_id, product_name, unit_price
FROM public.products
ORDER BY unit_price ASC, product_id ASC
LIMIT 10;

-- @block Različiti statusi porudžbina
SELECT DISTINCT status
FROM public.orders
ORDER BY status ASC;
