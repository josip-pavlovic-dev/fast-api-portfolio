-- Oblast 06, lekcija 02: PostgreSQL AVG()
-- Teorija: ../../06_postgresql_aggregate_functions/02_postgresql_AVG_function.md
-- Svi blokovi su read-only i namenjeni bazi chinook_postgresql_practice.
-- Poveži se sa PostgreSQL klasterom na portu 5433.
-- SQLTools: pokreni pojedinačni blok ili označeni upit sa Run Selected Query.

-- @block Vežba 1: Prosek trajanja numera i tip rezultata
SELECT
    COUNT(milliseconds) AS durations_counted,
    AVG(milliseconds) AS average_milliseconds,
    ROUND(AVG(milliseconds), 2) AS rounded_average_milliseconds,
    ROUND(AVG(milliseconds) / 60000.0, 2) AS average_minutes,
    pg_typeof(AVG(milliseconds)) AS average_type
FROM public.tracks;

-- @block Vežba 2: AVG() nad numeric iznosima i DISTINCT vrednostima
SELECT
    AVG(total) AS average_invoice,
    AVG(DISTINCT total) AS average_distinct_amount,
    AVG(total) FILTER (WHERE billing_country = 'USA') AS average_usa_invoice,
    pg_typeof(AVG(total)) AS average_type
FROM public.invoices;

-- @block Vežba 3: Prosek po albumu; LIMIT prikazuje prvih deset grupa
SELECT
    album_id,
    COUNT(*) AS track_rows,
    COUNT(milliseconds) AS durations_counted,
    AVG(milliseconds) AS average_milliseconds,
    ROUND(AVG(milliseconds) / 60000.0, 2) AS average_minutes
FROM public.tracks
GROUP BY album_id
ORDER BY album_id
LIMIT 10;

-- @block Vežba 4: Deljenje pre i posle računanja proseka
SELECT
    ROUND(AVG(milliseconds) / 60000.0, 2) AS average_after_averaging,
    ROUND(AVG(milliseconds / 60000), 2) AS average_after_integer_division
FROM public.tracks
WHERE album_id = 1;

-- @block Vežba 5: NULL se ignoriše, a nula učestvuje u proseku
WITH sample(value) AS (
    VALUES (0::numeric), (10::numeric), (NULL::numeric)
)
SELECT
    COUNT(*) AS input_rows,
    COUNT(value) AS values_counted,
    AVG(value) AS average_value
FROM sample;

-- @block Vežba 6: Prazan ulaz i redovi sa svim vrednostima NULL
SELECT
    'empty input' AS input_case,
    COUNT(*) AS row_count,
    COUNT(value) AS values_counted,
    AVG(value) AS average_value
FROM (
    SELECT NULL::numeric AS value
    WHERE FALSE
) AS empty_input
UNION ALL
SELECT
    'all NULL values',
    COUNT(*),
    COUNT(value),
    AVG(value)
FROM (
    VALUES (NULL::numeric), (NULL::numeric)
) AS all_null(value);

-- @block Vežba 7: AVG() i AVG(DISTINCT ...) računaju različite skupove vrednosti
WITH sample(value) AS (
    VALUES (60000::integer), (60000), (120000), (NULL::integer)
)
SELECT
    AVG(value) AS average_all_values,
    AVG(DISTINCT value) AS average_distinct_values
FROM sample;

-- @block Vežba 8: Poređenje ukupnog, neponderisanog i ponderisanog proseka
WITH sample(group_id, value) AS (
    VALUES ('A', 10::numeric), ('B', 0::numeric), ('B', 0::numeric), ('B', 0::numeric)
),
group_averages AS (
    SELECT
        group_id,
        AVG(value) AS group_average,
        COUNT(value) AS value_count
    FROM sample
    GROUP BY group_id
)
SELECT
    (SELECT AVG(value) FROM sample) AS overall_average,
    (SELECT AVG(group_average) FROM group_averages) AS unweighted_group_average,
    (
        SELECT SUM(group_average * value_count) / SUM(value_count)
        FROM group_averages
    ) AS weighted_group_average;

-- @block Vežba 9: Uslovni prosek sa CASE i FILTER
WITH sample(category, value) AS (
    VALUES ('paid', 100::numeric), ('paid', 200::numeric), ('free', 0::numeric)
)
SELECT
    AVG(CASE WHEN category = 'paid' THEN value END) AS average_paid_case,
    AVG(CASE WHEN category = 'paid' THEN value ELSE 0 END) AS average_with_zeroes,
    AVG(value) FILTER (WHERE category = 'paid') AS average_paid_filter
FROM sample;

-- @block Vežba 10: Eksplicitno pretvaranje tekstualnih brojeva
WITH numeric_text(value) AS (
    VALUES ('10'::text), ('20'::text)
)
SELECT AVG(value::numeric) AS average_value
FROM numeric_text;
-- Neispravan tekst, npr. 'not numeric', izaziva grešku pri konverziji u numeric.
