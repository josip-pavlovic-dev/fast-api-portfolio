-- Oblast 12, lekcija 08: SQLite for developers
-- Teorija:
-- ../../../12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.md
-- CLI:
-- ../../../playground/cli/19_SQLite_for_developers.txt
-- SQLAlchemy:
-- ../../../sqlalchemy_brightwater/playground/12_DB_administration_looking_after_a_DB_UPDATED/08_SQLite_for_developers.py
--
-- Prvi deo koristi read-only Brightwater parametre.
-- Drugi deo koristi memorijsku bazu za batch i RETURNING.

.bail on
.headers on
.mode column

.parameter init
.parameter set :CID 42

-- @block 1: CLI parameter setup
-- U read-only Brightwater CLI sesiji parameter 42 je postavljen.

-- @block 2: Parametar za customer 42
SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = :CID;

-- @block 3: Parametar za customer 7
.parameter set :CID 7

SELECT customer_id, first_name, last_name, city
FROM customers
WHERE customer_id = :CID;

-- @block 4: Smith count
SELECT COUNT(*) AS smith_count
FROM customers
WHERE last_name = 'Smith';

-- @block 5: Injection value kao jedan parameter
.parameter set :NAME "Smith' OR '1'='1"

SELECT COUNT(*) AS parameter_count
FROM customers
WHERE last_name = :NAME;

-- @block 5: Memorijska batch tabela
DROP TABLE IF EXISTS batch_items;

CREATE TABLE batch_items (
    id INTEGER PRIMARY KEY,
    value INTEGER NOT NULL
);

BEGIN;

WITH RECURSIVE n(i) AS (
    VALUES(1)
    UNION ALL
    SELECT i + 1
    FROM n
    WHERE i < 1000
)
INSERT INTO batch_items(id, value)
SELECT i, i * 10
FROM n;

COMMIT;

SELECT
    COUNT(*) AS batch_rows,
    SUM(value) AS batch_sum
FROM batch_items;

-- @block 6: RETURNING
CREATE TABLE IF NOT EXISTS test_items (
    id INTEGER PRIMARY KEY,
    value INTEGER NOT NULL
);

DELETE FROM test_items;

INSERT INTO test_items(value)
VALUES (10)
RETURNING id;

SELECT * FROM test_items;

-- @block 7: App startup settings
PRAGMA foreign_keys = ON;
PRAGMA busy_timeout = 5000;
PRAGMA synchronous = NORMAL;
PRAGMA optimize;

PRAGMA foreign_keys;
PRAGMA busy_timeout;
PRAGMA synchronous;

-- @block 8: Health check
PRAGMA integrity_check;
PRAGMA foreign_key_check;
