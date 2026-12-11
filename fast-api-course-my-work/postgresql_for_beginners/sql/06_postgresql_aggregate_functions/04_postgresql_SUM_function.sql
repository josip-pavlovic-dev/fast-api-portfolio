-- Oblast 06, lekcija 04: PostgreSQL SUM()
-- Teorija: ../../06_postgresql_aggregate_functions/04_postgresql_SUM_function.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: pokreni pojedinačni blok ili označeni upit sa Run Selected Query.

-- @block Vežba 1: Zbir računa i tip rezultata
SELECT
    COUNT(*) AS invoice_rows,
    COUNT(total) AS non_null_totals,
    SUM(total) AS invoice_total,
    pg_typeof(SUM(total)) AS sum_type
FROM public.invoices;

-- @block Vežba 2: Zbir trajanja numera po albumu
SELECT
    album_id,
    COUNT(*) AS track_count,
    SUM(milliseconds) AS total_milliseconds,
    SUM(milliseconds) / 60000 AS whole_minutes,
    ROUND(SUM(milliseconds) / 60000.0, 2) AS precise_minutes
FROM public.tracks
GROUP BY album_id
ORDER BY album_id
LIMIT 10;

-- @block Vežba 3: Celobrojno deljenje naspram decimalnog deljenja
SELECT
    SUM(milliseconds) / 60000 AS whole_minutes,
    SUM(milliseconds) / 60000.0 AS precise_minutes
FROM public.tracks
WHERE album_id = 1;

-- @block Vežba 4: Tipovi koje SUM() vraća za različite tipove ulaza
SELECT
    pg_typeof(SUM(1::smallint)) AS smallint_sum,
    pg_typeof(SUM(1::integer)) AS integer_sum,
    pg_typeof(SUM(1::bigint)) AS bigint_sum,
    pg_typeof(SUM(1::numeric)) AS numeric_sum,
    pg_typeof(SUM(1::real)) AS real_sum,
    pg_typeof(SUM(1::double precision)) AS double_sum;

-- @block Vežba 5: SUM(integer) vraća bigint, SUM(bigint) vraća numeric
SELECT SUM(value) AS integer_sum
FROM (
    VALUES (2147483647::integer), (2147483647::integer)
) AS integer_values(value);

SELECT
    SUM(value) AS bigint_sum,
    pg_typeof(SUM(value)) AS result_type
FROM (
    VALUES (9223372036854775807::bigint), (1::bigint)
) AS bigint_values(value);

-- @block Vežba 6: NULL se ignoriše, nula ulazi u zbir
WITH sample(value) AS (
    VALUES (10::numeric), (20::numeric), (NULL::numeric)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS non_null_values,
    SUM(value) AS total
FROM sample;

-- @block Vežba 7: Prazan zbir i eksplicitna podrazumevana nula
SELECT
    SUM(total) AS empty_sum,
    COALESCE(SUM(total), 0::numeric) AS empty_sum_as_zero
FROM public.invoices
WHERE FALSE;

-- @block Vežba 8: ALL je podrazumevan, DISTINCT sabira jedinstvene vrednosti
WITH sample(value) AS (
    VALUES (1::integer), (1), (NULL::integer)
)
SELECT
    SUM(value) AS default_all,
    SUM(ALL value) AS explicit_all,
    SUM(DISTINCT value) AS distinct_values
FROM sample;

-- @block Vežba 9: Uslovni zbir pomoću FILTER i CASE
SELECT
    SUM(total) AS all_invoice_amounts,
    SUM(total) FILTER (WHERE billing_country = 'USA') AS us_invoice_amounts,
    SUM(CASE WHEN billing_country = 'USA' THEN total END) AS us_total_with_case
FROM public.invoices;

-- @block Vežba 10: Floating-point zbir je približan
SELECT SUM(value) AS sum_float
FROM (
    VALUES (0.1::double precision), (0.2::double precision)
) AS floating_values(value);

-- @block Vežba 11: Eksplicitno pretvaranje tekstualnih brojeva
WITH numeric_text(value) AS (
    VALUES ('10'::text), ('20'::text)
)
SELECT SUM(value::numeric) AS numeric_total
FROM numeric_text;
-- Tekst koji nije validan zapis za numeric izaziva grešku pri konverziji.

-- @block Vežba 12: Zbir stavki i zbir iznosa računa
SELECT
    SUM(unit_price * quantity) AS invoice_item_total,
    SUM(unit_price) AS sum_unit_prices,
    SUM(quantity) AS sold_units
FROM public.invoice_items;

-- @block Vežba 13: Zbir roditeljske vrednosti se ponavlja posle JOIN-a
SELECT
    SUM(i.total) AS sum_after_join,
    (
        SELECT SUM(total)
        FROM public.invoices
    ) AS sum_once_per_invoice,
    COUNT(*) AS invoice_item_pairs,
    COUNT(DISTINCT i.invoice_id) AS distinct_invoices,
    SUM(DISTINCT i.total) AS incorrect_distinct_amount_sum
FROM public.invoices AS i
INNER JOIN public.invoice_items AS ii
    ON ii.invoice_id = i.invoice_id;
