-- Oblast 08, lekcija 01: SELECT, kolone, izrazi i aliasi
-- Teorija: ../../08_querying_data_UPDATED/01_postgresql_select_columns_expressions_and_aliases.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block SELECT izrazi i tipovi bez čitanja tabele
SELECT
    7 + 7 AS zbir,
    5 / 2 AS celobrojno_deljenje,
    5.0 / 2 AS numeric_deljenje,
    pg_typeof(5 / 2) AS celobrojni_tip,
    pg_typeof(5.0 / 2) AS numeric_tip;

-- @block Brzi pregled prvih pet proizvoda
SELECT *
FROM public.products
ORDER BY product_id
LIMIT 5;

-- @block Izaberi samo potrebne kolone
SELECT product_id, product_name, unit_price, unit_cost
FROM public.products
ORDER BY product_id
LIMIT 5;

-- @block Izrazi, decimalni procenat i aliasi
SELECT
    product_id,
    product_name,
    unit_price,
    unit_cost,
    unit_price - unit_cost AS price_cost_difference,
    ROUND((unit_price - unit_cost) * 100.0 / unit_price, 1) AS difference_pct
FROM public.products
ORDER BY product_id
LIMIT 5;

-- @block Alias u ORDER BY i stabilan dodatni kriterijum
SELECT
    product_id,
    product_name,
    ROUND(unit_price - unit_cost, 2) AS price_cost_difference
FROM public.products
ORDER BY price_cost_difference DESC, product_id
LIMIT 5;

-- @block Filtriraj po izvornom izrazu, a ne aliasu iz SELECT liste
SELECT
    product_id,
    product_name,
    ROUND(unit_price - unit_cost, 2) AS price_cost_difference
FROM public.products
WHERE unit_price - unit_cost > 50
ORDER BY product_id;
-- U početnoj kopiji: 18 proizvoda.

-- Alias iz SELECT liste nije dostupan u WHERE istog nivoa upita.
-- Sledeći primer namerno nije aktivan SQL:
-- SELECT product_name, unit_price - unit_cost AS price_cost_difference
-- FROM public.products
-- WHERE price_cost_difference > 50;

-- @block Filtriranje aliasa preko izvedene tabele
SELECT product_id, product_name, price_cost_difference
FROM (
    SELECT
        product_id,
        product_name,
        unit_price - unit_cost AS price_cost_difference
    FROM public.products
) AS calculated_products
WHERE price_cost_difference > 50
ORDER BY product_id;

-- @block Vežba: cena uvećana za pretpostavljenu stopu od osam procenata
SELECT
    product_name,
    unit_price,
    ROUND(unit_price * 1.08, 2) AS price_with_tax
FROM public.products
ORDER BY product_id
LIMIT 3;
-- Nastavna pretpostavka; ne menja cenu i nije stvarna poreska stopa.

-- @block Nula-bezbedno deljenje za opšti slučaj
SELECT 10::numeric / NULLIF(0::numeric, 0::numeric) AS rezultat_za_nulti_imenilac;
