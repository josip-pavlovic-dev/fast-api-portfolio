-- Oblast 12, lekcija 01: CSV i JSON izvoz, plus bezbedna provera vrednosti.
-- Poveži se na brightwater_postgresql_practice na PostgreSQL 19, port 5433.
-- Ova skripta je samo za čitanje; ne koristi serversku putanju i ne uvozi podatke.

-- @block
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('transaction_read_only') AS transaction_read_only,
    version() AS server_version;

-- @block
SELECT COUNT(*) AS october_order_count
FROM orders
WHERE order_date >= DATE '2026-10-01'
  AND order_date < DATE '2026-11-01';

-- @block
COPY (
    SELECT
        order_id,
        customer_id,
        store_id,
        channel,
        order_date,
        status,
        shipped_date
    FROM orders
    WHERE order_date >= DATE '2026-10-01'
      AND order_date < DATE '2026-11-01'
    ORDER BY order_id
) TO STDOUT
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- @block
SELECT jsonb_pretty(
    COALESCE(
        jsonb_agg(to_jsonb(store_row) ORDER BY store_id),
        '[]'::jsonb
    )
) AS stores_json
FROM (
    SELECT store_id, store_name, city, state, opened_on, sq_ft
    FROM stores
) AS store_row;

-- @block
SELECT
    input_value,
    pg_input_is_valid(input_value, 'integer') AS is_valid_integer
FROM (
    VALUES ('13'), ('not-an-integer'), ('')
) AS sample_values(input_value);

-- @block
SELECT
    input_value,
    pg_input_is_valid(input_value, 'jsonb') AS is_valid_jsonb
FROM (
    VALUES ('{"material":"copper"}'), ('{material: copper}')
) AS sample_values(input_value);
