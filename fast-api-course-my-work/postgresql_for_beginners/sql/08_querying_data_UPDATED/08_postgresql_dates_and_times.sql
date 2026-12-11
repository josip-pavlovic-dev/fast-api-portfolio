-- Oblast 08, lekcija 08: datumi i vreme u PostgreSQL-u
-- Teorija: ../../08_querying_data_UPDATED/08_postgresql_dates_and_times.md
-- Read-only primeri za brightwater_postgresql_practice na portu 5433.
-- Pokreni pojedinačni blok sa Run Selected Query ili učitaj fajl pomoću psql \i.

-- @block Potvrdi bazu, port, verziju servera i vremensku zonu sesije
SELECT
    current_database() AS database,
    current_setting('port') AS port,
    current_setting('TimeZone') AS session_timezone,
    version();

-- @block PostgreSQL temporalni literali i tipovi
SELECT
    DATE '2026-03-07' AS calendar_date,
    TIME '14:30:00' AS time_without_timezone,
    TIMESTAMP '2026-03-07 14:30:00' AS timestamp_without_timezone,
    TIMESTAMPTZ '2026-03-07 14:30:00-05' AS timestamp_with_timezone;

-- @block Trenutni datum, trenutak transakcije i sat
SELECT
    current_date AS session_date,
    current_timestamp AS transaction_started_at,
    statement_timestamp() AS statement_started_at,
    clock_timestamp() AS wall_clock_now,
    current_setting('TimeZone') AS session_timezone;

-- @block Proveri stvarne date tipove za datume porudžbine
SELECT
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'orders'
  AND column_name IN ('order_date', 'shipped_date')
ORDER BY ordinal_position;

-- @block Broj porudžbina u martu pomoću poluotvorenog opsega
SELECT COUNT(*) AS march_orders
FROM public.orders
WHERE order_date >= DATE '2026-03-01'
  AND order_date < DATE '2026-04-01';
-- U početnoj kopiji: 150.

-- @block Poređenje direktnog opsega sa EXTRACT filterom
SELECT COUNT(*) AS march_orders
FROM public.orders
WHERE EXTRACT(YEAR FROM order_date) = 2026
  AND EXTRACT(MONTH FROM order_date) = 3;
-- U početnoj kopiji takođe: 150.

-- @block Izdvoji godinu, mesec, DOW i ISO dan u sedmici
SELECT
    order_id,
    order_date,
    EXTRACT(YEAR FROM order_date) AS order_year,
    EXTRACT(MONTH FROM order_date) AS order_month,
    EXTRACT(DOW FROM order_date) AS dow,
    EXTRACT(ISODOW FROM order_date) AS isodow
FROM public.orders
ORDER BY order_date, order_id
LIMIT 10;

-- @block Formatirani tekst naspram tipizovanog početka meseca
SELECT
    order_date,
    TO_CHAR(order_date, 'YYYY-MM') AS formatted_year_month,
    DATE_TRUNC('month', order_date::timestamp)::date AS month_start_date
FROM public.orders
ORDER BY order_date, order_id
LIMIT 10;

-- @block Grupisanje porudžbina po mesecu
SELECT
    DATE_TRUNC('month', order_date::timestamp)::date AS order_month,
    COUNT(*) AS orders
FROM public.orders
GROUP BY DATE_TRUNC('month', order_date::timestamp)::date
ORDER BY order_month;

-- @block Svi dani u sedmici numerisani po DOW i ISO DOW
SELECT
    EXTRACT(DOW FROM DATE '2026-03-07') AS saturday_dow,
    EXTRACT(ISODOW FROM DATE '2026-03-07') AS saturday_isodow,
    EXTRACT(DOW FROM DATE '2026-03-08') AS sunday_dow,
    EXTRACT(ISODOW FROM DATE '2026-03-08') AS sunday_isodow;

-- @block Ukupno subota i martovske subote
SELECT
    COUNT(*) FILTER (WHERE EXTRACT(ISODOW FROM order_date) = 6) AS all_saturdays,
    COUNT(*) FILTER (
        WHERE order_date >= DATE '2026-03-01'
          AND order_date < DATE '2026-04-01'
          AND EXTRACT(ISODOW FROM order_date) = 6
    ) AS march_saturdays
FROM public.orders;
-- U početnoj kopiji: 496 ukupno i 21 u martu 2026.

-- @block Datum i mesec: sabiranje, oduzimanje i simbolički AGE
SELECT
    DATE '2026-03-07' + 2 AS date_plus_two_days,
    DATE '2026-03-09' - DATE '2026-03-07' AS days_between,
    DATE '2026-01-31' + INTERVAL '1 month' AS one_month_later,
    DATE '2026-03-31' - DATE '2026-02-28' AS calendar_days,
    AGE(DATE '2026-03-31', DATE '2026-02-28') AS symbolic_calendar_age;

-- @block Prosečno vreme do slanja za sve online porudžbine
SELECT
    COUNT(*) AS online_orders,
    COUNT(shipped_date) AS orders_with_ship_date,
    COUNT(*) FILTER (WHERE shipped_date IS NULL) AS orders_without_ship_date,
    COUNT(shipped_date - order_date) AS calculated_day_differences,
    ROUND(AVG(shipped_date - order_date), 1) AS avg_days_to_ship
FROM public.orders
WHERE channel = 'Online';
-- U početnoj kopiji: 1360, 1264, 96, 1264 i 2.7 dana.

-- @block Vremenska zona ulaznog podatka i eksplicitno lokalno vreme
SELECT
    TIMESTAMP '2026-03-07 12:00:00-05' AS timestamp_without_timezone,
    TIMESTAMPTZ '2026-03-07 12:00:00-05' AS zoned_instant,
    TIMESTAMPTZ '2026-03-07 12:00:00-05'
        AT TIME ZONE 'America/New_York' AS local_wall_time;

-- @block Kalendarski dan i 24 protekla sata preko DST promene
WITH base AS (
    SELECT TIMESTAMP '2026-03-07 12:00:00'
        AT TIME ZONE 'America/New_York' AS instant
)
SELECT
    instant AT TIME ZONE 'America/New_York' AS local_start,
    (instant AT TIME ZONE 'America/New_York') + INTERVAL '1 day'
        AS next_calendar_day_at_same_local_time,
    (instant + INTERVAL '24 hours') AT TIME ZONE 'America/New_York'
        AS local_time_after_24_elapsed_hours
FROM base;
-- Podne 7. marta -> podne 8. marta po kalendaru; 24 sata kasnije je 13:00 lokalno.

-- @block Plan za direktan opseg po datumu (bez izmene baze)
EXPLAIN (COSTS OFF)
SELECT COUNT(*)
FROM public.orders
WHERE order_date >= DATE '2026-03-01'
  AND order_date < DATE '2026-04-01';
