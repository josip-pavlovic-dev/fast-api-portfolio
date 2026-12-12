-- Oblast 12, lekcija 09: rad sa više PostgreSQL baza
-- Pokreni isti read-only fajl posebno nad Brightwater i Chinook bazom.
-- Psql runner povezuje se na obe baze na portu 5433.

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

-- @block 1: Potvrdi ciljnu bazu i read-only transakciju
SELECT
    current_database() AS database_name,
    current_setting('port') AS server_port,
    current_setting('server_version_num')::integer / 10000
        AS server_major_version,
    current_setting('transaction_read_only') AS transaction_read_only,
    current_setting('transaction_isolation') AS transaction_isolation;

-- @block 2: Uporedi broj redova lokalne customers tabele
SELECT count(*) AS customer_rows
FROM public.customers;

COMMIT;
