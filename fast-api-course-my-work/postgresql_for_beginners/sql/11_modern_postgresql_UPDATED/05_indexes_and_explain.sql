-- Oblast 11, lekcija 05: indeksi i EXPLAIN u PostgreSQL-u
-- Teorija:
--   ../../11_modern_postgresql_UPDATED/05_postgresql_indexes_and_explain.md
-- SQLAlchemy:
--   ../../sqlalchemy_postgresql_brightwater/playground/11_modern_postgresql_UPDATED/05_indexes_and_explain.py
--
-- Ovaj fajl pokreće se nad sql_learning na portu 5433, nikada nad Brightwater-om.
-- Pokreni ceo fajl u jednoj psql sesiji; blokovi koriste istu privremenu tabelu.
-- Svi primeri koriste TEMP TABLE i završavaju se ROLLBACK naredbom.

BEGIN;

-- @block 1: Sintetička tabela i statistike u trenutnoj transakciji
CREATE TEMP TABLE index_lab (
    id integer NOT NULL,
    bucket integer NOT NULL,
    item_name text NOT NULL,
    created_on date NOT NULL
);

INSERT INTO index_lab (id, bucket, item_name, created_on)
SELECT
    n,
    n % 100,
    'Item-' || lpad(n::text, 6, '0'),
    DATE '2026-01-01' + ((n - 1) % 365)
FROM generate_series(1, 100000) AS series(n);

ANALYZE index_lab;

-- @block 2: Plan pre indeksa
EXPLAIN (COSTS OFF)
SELECT id, item_name
FROM index_lab
WHERE bucket = 42;

EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, item_name
FROM index_lab
WHERE bucket = 42;

-- @block 3: B-tree indeks za selektivan filter
CREATE INDEX index_lab_bucket_idx
ON index_lab (bucket);

ANALYZE index_lab;

EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, item_name
FROM index_lab
WHERE bucket = 42;

-- @block 4: Izrazni indeks za case-insensitive pretragu
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id
FROM index_lab
WHERE lower(item_name) = 'item-000042';

CREATE INDEX index_lab_lower_item_idx
ON index_lab (lower(item_name));

ANALYZE index_lab;

EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id
FROM index_lab
WHERE lower(item_name) = 'item-000042';

-- @block 5: Kompozitni indeks, sortiranje i PostgreSQL 19 skip scan
CREATE INDEX index_lab_bucket_date_idx
ON index_lab (bucket, created_on);

ANALYZE index_lab;

EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, created_on
FROM index_lab
WHERE bucket = 42
  AND created_on >= DATE '2026-01-01'
  AND created_on < DATE '2026-02-01'
ORDER BY created_on;

EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, created_on
FROM index_lab
WHERE created_on >= DATE '2026-01-01'
  AND created_on < DATE '2026-02-01';

-- @block 6: Ukloni sve privremene objekte promenom transakcije
ROLLBACK;
