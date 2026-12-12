-- Oblast 12, lekcija 07: SET LOCAL važi samo do kraja transakcije.
-- Pokreni na PostgreSQL 19 portu 5433, isključivo u sql_learning.
-- Nema trajnog DDL/DML; ROLLBACK vraća sve transakcione postavke.

-- @block 1: Zaštita od pogrešne scratch baze ili neočekivanog read-only režima
DO $preflight$
BEGIN
    IF current_database() <> 'sql_learning'
       OR current_setting('port') <> '5433'
       OR (current_setting('server_version_num')::integer / 10000) <> 19
       OR current_setting('transaction_read_only') <> 'off' THEN
        RAISE EXCEPTION
            'Očekivan je sql_learning PostgreSQL 19/5433 u read-write režimu; baza=%, port=%, verzija=%, read_only=%',
            current_database(),
            current_setting('port'),
            current_setting('server_version'),
            current_setting('transaction_read_only');
    END IF;
END
$preflight$;

-- @block 2: Vrednosti pre transakcije
SELECT
    current_setting('lock_timeout') AS lock_timeout_before,
    current_setting('statement_timeout') AS statement_timeout_before;

-- @block 3: Privremene vrednosti; obe se vraćaju na kraju transakcije
BEGIN;
SET LOCAL lock_timeout = '350ms';
SET LOCAL statement_timeout = '5s';

SELECT
    current_setting('lock_timeout') AS lock_timeout_inside_transaction,
    current_setting('statement_timeout') AS statement_timeout_inside_transaction;

ROLLBACK;

-- @block 4: Provera da je ROLLBACK vratio vrednosti sesije
SELECT
    current_setting('lock_timeout') AS lock_timeout_after_rollback,
    current_setting('statement_timeout') AS statement_timeout_after_rollback,
    current_setting('transaction_read_only') AS transaction_read_only_after_rollback;
