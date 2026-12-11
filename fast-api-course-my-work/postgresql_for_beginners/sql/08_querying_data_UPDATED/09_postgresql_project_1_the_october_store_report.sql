-- Oblast 08, projekat 1: oktobarski izveštaj prodavnice
-- Teorija: ../../08_querying_data_UPDATED/09_postgresql_project_1_the_october_store_report.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi bazu, port i PostgreSQL verziju
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    version();

-- @block Potvrdi ID-jeve prodavnica iz primera
SELECT
    store_id,
    store_name,
    city
FROM public.stores
WHERE store_id IN (1, 2)
ORDER BY store_id;
-- U početnoj kopiji: 1 = Brightwater Austin, 2 = Brightwater Denver.

-- @block Austin, oktobar 2026: detaljni izveštaj
SELECT
    o.order_id,
    o.order_date,
    CASE EXTRACT(DOW FROM o.order_date)
        WHEN 0 THEN 'Sunday'
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
        ELSE 'Unknown'
    END AS weekday,
    o.status,
    CASE
        WHEN o.status IN ('Cancelled', 'Returned') THEN 'CHECK'
        ELSE ''
    END AS check_flag
FROM public.orders AS o
WHERE o.store_id = 1
  AND o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
ORDER BY o.order_date, o.order_id;
-- U početnoj kopiji: 12 redova; porudžbine 13288 i 13303 imaju CHECK.

-- @block Oktobar 2026: problematične porudžbine svih prodavnica
SELECT
    o.order_id,
    o.store_id,
    o.order_date,
    o.status
FROM public.orders AS o
WHERE o.store_id IS NOT NULL
  AND o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
  AND o.status IN ('Cancelled', 'Returned')
ORDER BY o.store_id, o.order_date, o.order_id;
-- U početnoj kopiji: 7 redova, uključujući Austin.

-- @block Alternativno tumačenje: problematične porudžbine drugih prodavnica osim Austina
SELECT
    o.order_id,
    o.store_id,
    o.order_date,
    o.status
FROM public.orders AS o
WHERE o.store_id IS NOT NULL
  AND o.store_id <> 1
  AND o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01'
  AND o.status IN ('Cancelled', 'Returned')
ORDER BY o.store_id, o.order_date, o.order_id;
-- U početnoj kopiji: 5 redova; ovo nije glavni zadatak koji traži sve prodavnice.

-- @block Austin, oktobar 2026: zbirni izveštaj
SELECT
    COUNT(*) AS order_count,
    COUNT(o.shipped_date) AS orders_with_shipped_date,
    MIN(o.order_date) AS first_order_date,
    MAX(o.order_date) AS last_order_date
FROM public.orders AS o
WHERE o.store_id = 1
  AND o.order_date >= DATE '2026-10-01'
  AND o.order_date < DATE '2026-11-01';
-- U početnoj kopiji: 12, 11, 2026-10-01 i 2026-10-30.

-- @block Denver, septembar 2026: detaljni izveštaj
SELECT
    o.order_id,
    o.order_date,
    CASE EXTRACT(DOW FROM o.order_date)
        WHEN 0 THEN 'Sunday'
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
        ELSE 'Unknown'
    END AS weekday,
    o.status,
    CASE
        WHEN o.status IN ('Cancelled', 'Returned') THEN 'CHECK'
        ELSE ''
    END AS check_flag
FROM public.orders AS o
WHERE o.store_id = 2
  AND o.order_date >= DATE '2026-09-01'
  AND o.order_date < DATE '2026-10-01'
ORDER BY o.order_date, o.order_id;
-- U početnoj kopiji: 19 redova.

-- @block Denver, septembar 2026: problematični statusi
SELECT
    o.order_id,
    o.store_id,
    o.order_date,
    o.status
FROM public.orders AS o
WHERE o.store_id = 2
  AND o.order_date >= DATE '2026-09-01'
  AND o.order_date < DATE '2026-10-01'
  AND o.status IN ('Cancelled', 'Returned')
ORDER BY o.order_date, o.order_id;
-- U početnoj kopiji: nema redova.

-- @block Denver, septembar 2026: zbirni izveštaj
SELECT
    COUNT(*) AS order_count,
    COUNT(o.shipped_date) AS orders_with_shipped_date,
    MIN(o.order_date) AS first_order_date,
    MAX(o.order_date) AS last_order_date
FROM public.orders AS o
WHERE o.store_id = 2
  AND o.order_date >= DATE '2026-09-01'
  AND o.order_date < DATE '2026-10-01';
-- U početnoj kopiji: 19, 19, 2026-09-03 i 2026-09-30.
