-- Oblast 08, lekcija 04: NULL — nedostajuća vrednost
-- Teorija: ../../08_querying_data_UPDATED/04_postgresql_null_the_missing_value.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi ciljnu bazu i port
SELECT current_database() AS database, current_setting('port') AS port;

-- @block Namerno pogrešno: poređenje sa NULL ne pronalazi nedostajuće vrednosti
SELECT COUNT(*) AS incorrect_matches
FROM public.customers
WHERE email = NULL;
-- Rezultat: 0, iako postoje redovi sa email IS NULL.

-- @block Ispravno: kupci bez emaila
SELECT customer_id, first_name, last_name, email
FROM public.customers
WHERE email IS NULL
ORDER BY customer_id
LIMIT 10;
-- Ukupan broj u trenutnoj kopiji: 27.

-- @block Broj kupaca sa emailom
SELECT COUNT(*) AS customers_with_email
FROM public.customers
WHERE email IS NOT NULL;
-- U trenutnoj kopiji: 473.

-- @block NULL i prazan string su različita stanja
SELECT
    COUNT(*) FILTER (WHERE email IS NULL) AS missing_email,
    COUNT(*) FILTER (WHERE email = '') AS empty_email,
    COUNT(*) FILTER (WHERE BTRIM(email) = '') AS blank_email
FROM public.customers;
-- U trenutnoj kopiji: 27, 0, 0.

-- @block Tro-vrednosna logika i ispravni NULL predikati
SELECT
    NULL::text = NULL::text AS equal_nulls,
    NULL::text <> NULL::text AS unequal_nulls,
    NULL::text IS NULL AS is_missing,
    NULL::text IS NOT NULL AS is_present;
-- Rezultati: NULL, NULL, TRUE, FALSE.

-- @block Null-bezbedno poređenje
SELECT
    NULL::text IS DISTINCT FROM NULL::text AS two_nulls_are_distinct,
    NULL::text IS DISTINCT FROM ''::text AS null_differs_from_empty,
    NULL::text IS NOT DISTINCT FROM NULL::text AS two_nulls_are_not_distinct;
-- Rezultati: FALSE, TRUE, TRUE.

-- @block COUNT(*) naspram COUNT(kolona) i COUNT(DISTINCT kolona)
SELECT
    COUNT(*) AS all_customers,
    COUNT(email) AS customers_with_email,
    COUNT(loyalty_tier) AS customers_with_tier,
    COUNT(DISTINCT email) AS distinct_non_null_emails
FROM public.customers;
-- U trenutnoj kopiji: all_customers 500, customers_with_email 473,
-- customers_with_tier 215.

-- @block Broj nedostajućih vrednosti po kolonama
SELECT
    COUNT(*) - COUNT(email) AS missing_email,
    COUNT(*) - COUNT(loyalty_tier) AS missing_tier
FROM public.customers;
-- U trenutnoj kopiji: 27 i 285.

-- @block Kupci kojima nedostaje bar jedno polje
SELECT COUNT(*) AS missing_either
FROM public.customers
WHERE email IS NULL
   OR loyalty_tier IS NULL;
-- U trenutnoj kopiji: 294.

-- @block Kupci kojima nedostaju oba polja
SELECT COUNT(*) AS missing_both
FROM public.customers
WHERE email IS NULL
  AND loyalty_tier IS NULL;
-- U trenutnoj kopiji: 18; 27 + 285 - 18 = 294.

-- @block COALESCE menja samo prikaz u rezultatu
SELECT
    customer_id,
    first_name,
    COALESCE(loyalty_tier, 'None yet') AS tier_for_display,
    COALESCE(email, '(no email)') AS email_for_display
FROM public.customers
WHERE loyalty_tier IS NULL
   OR email IS NULL
ORDER BY email NULLS FIRST, customer_id
LIMIT 10;

-- @block COALESCE sa praznim stringom
SELECT
    COALESCE(NULL::text, 'fallback') AS replacement_for_null,
    COALESCE(''::text, 'fallback') AS empty_string_is_not_null;

-- @block NULLIF može učiniti deljenje nulom nedefinisanim, umesto greškom
SELECT
    10::numeric / NULLIF(0::numeric, 0::numeric) AS ratio_when_denominator_is_zero;
-- Rezultat je NULL.

-- @block Agregati preskaču NULL, COALESCE uključuje zamensku nulu
SELECT
    COUNT(*) AS stores,
    COUNT(sq_ft) AS stores_with_known_area,
    AVG(sq_ft) AS average_known_area,
    AVG(COALESCE(sq_ft, 0)) AS average_if_missing_area_is_zero
FROM public.stores;
-- U trenutnoj kopiji: 6, 5, 11400, 9500.

-- @block Prodavnice bez poznate površine
SELECT store_id, store_name, sq_ft
FROM public.stores
WHERE sq_ft IS NULL
ORDER BY store_id;
-- U trenutnoj kopiji: Brightwater Chicago.

-- @block Izvorna površina i zamena samo za prikaz
SELECT
    store_id,
    store_name,
    sq_ft AS stored_value,
    COALESCE(sq_ft, 0) AS display_value
FROM public.stores
ORDER BY store_id;

-- @block LEFT JOIN čuva leve redove kada je uslov za desnu tabelu u ON
SELECT c.customer_id, o.order_id
FROM public.customers AS c
LEFT JOIN public.orders AS o
    ON o.customer_id = c.customer_id
   AND o.status = 'Cancelled'
WHERE c.customer_id BETWEEN 1 AND 5
ORDER BY c.customer_id, o.order_id;

-- @block NULL rezultat CHECK izraza nije isto što i FALSE
SELECT NULL::integer > 0 AS check_expression_result;
-- Rezultat je NULL; CHECK ograničenje samo po sebi ne zamenjuje NOT NULL.
