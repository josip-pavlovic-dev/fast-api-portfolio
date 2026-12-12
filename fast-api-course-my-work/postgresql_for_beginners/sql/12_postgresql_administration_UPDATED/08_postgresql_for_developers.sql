-- Oblast 12, lekcija 08: server-side bind parametri i bezbedan SQL.
-- Pokreni kroz 19_postgresql_for_developers.sh ili u Brightwater
-- transakciji REPEATABLE READ READ ONLY na PostgreSQL 19 portu 5433.
-- Ovaj fajl ne izvršava DDL ili DML nad poslovnim tabelama.

-- @block 1: Zaštita od pogrešne baze, porta, verzije ili transakcionog režima
DO $preflight$
BEGIN
    IF current_database() <> 'brightwater_postgresql_practice'
       OR current_setting('port') <> '5433'
       OR (current_setting('server_version_num')::integer / 10000) <> 19
       OR current_setting('transaction_read_only') <> 'on' THEN
        RAISE EXCEPTION
            'Očekivan je Brightwater PostgreSQL 19/5433 u READ ONLY transakciji; baza=%, port=%, verzija=%, read_only=%',
            current_database(),
            current_setting('port'),
            current_setting('server_version'),
            current_setting('transaction_read_only');
    END IF;
END
$preflight$;

-- @block 2: Server-side PREPARE koristi PostgreSQL $1 parametar
PREPARE lesson_12_08_customer_by_id(integer) AS
SELECT customer_id, first_name, last_name, city
FROM public.customers
WHERE customer_id = $1;

EXECUTE lesson_12_08_customer_by_id(42);
EXECUTE lesson_12_08_customer_by_id(7);
DEALLOCATE lesson_12_08_customer_by_id;

-- @block 3: Injection tekst se poredi kao jedna tekstualna vrednost
PREPARE lesson_12_08_last_name_count(text) AS
SELECT count(*) AS matching_customers
FROM public.customers
WHERE last_name = $1;

EXECUTE lesson_12_08_last_name_count('Smith');
EXECUTE lesson_12_08_last_name_count($value$Smith' OR '1'='1$value$);
DEALLOCATE lesson_12_08_last_name_count;
