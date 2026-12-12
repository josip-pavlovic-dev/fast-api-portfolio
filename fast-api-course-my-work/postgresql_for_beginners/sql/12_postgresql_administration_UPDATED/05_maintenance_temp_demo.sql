-- Oblast 12, lekcija 05: izolovan VACUUM / ANALYZE demo.
-- Pokreni ceo fajl kroz psql nad sql_learning na PostgreSQL 19 portu 5433.
-- Ne koristi --single-transaction: VACUUM ne može da radi u transakcionom bloku.
-- Sve izmene su ograničene na TEMP tabelu i nestaju zatvaranjem konekcije.

-- @block 1: Preflight za bazu, port, verziju i read-write režim
DO $preflight$
BEGIN
    IF current_database() <> 'sql_learning'
       OR current_setting('port') <> '5433'
       OR current_setting('server_version_num')::integer / 10000 <> 19
       OR current_setting('transaction_read_only') <> 'off' THEN
        RAISE EXCEPTION
            'Ovaj demo zahteva sql_learning na PostgreSQL 19 portu 5433 u read-write režimu.';
    END IF;
END
$preflight$;

-- @block 2: Napravi samo privremene redove i osveži početnu procenu
CREATE TEMP TABLE maintenance_demo_12_05 (
    id integer PRIMARY KEY,
    payload text NOT NULL
) ON COMMIT PRESERVE ROWS;

INSERT INTO maintenance_demo_12_05 (id, payload)
SELECT generated_id, repeat('x', 100)
FROM generate_series(1, 1000) AS generated_id;

ANALYZE maintenance_demo_12_05;

SELECT
    'after initial analyze' AS phase,
    (SELECT count(*) FROM pg_temp.maintenance_demo_12_05) AS exact_live_rows,
    relation.reltuples::bigint AS planner_estimated_rows,
    pg_size_pretty(pg_relation_size(relation.oid)) AS heap_size,
    pg_size_pretty(pg_total_relation_size(relation.oid)) AS total_relation_size
FROM pg_class AS relation
WHERE relation.oid = 'pg_temp.maintenance_demo_12_05'::regclass;

-- @block 3: Odbriši većinu redova; pre-vacuum provera čita samo katalog
DELETE FROM maintenance_demo_12_05
WHERE id <= 900;

SELECT
    'after delete, before vacuum' AS phase,
    relation.reltuples::bigint AS planner_estimated_rows,
    pg_size_pretty(pg_relation_size(relation.oid)) AS heap_size,
    pg_size_pretty(pg_total_relation_size(relation.oid)) AS total_relation_size
FROM pg_class AS relation
WHERE relation.oid = 'pg_temp.maintenance_demo_12_05'::regclass;

-- @block 4: Očisti mrtve verzije pa osveži statistiku planera
VACUUM (VERBOSE) maintenance_demo_12_05;
ANALYZE maintenance_demo_12_05;

SELECT
    'after vacuum and analyze' AS phase,
    (SELECT count(*) FROM pg_temp.maintenance_demo_12_05) AS exact_live_rows,
    relation.reltuples::bigint AS planner_estimated_rows,
    pg_size_pretty(pg_relation_size(relation.oid)) AS heap_size,
    pg_size_pretty(pg_total_relation_size(relation.oid)) AS total_relation_size
FROM pg_class AS relation
WHERE relation.oid = 'pg_temp.maintenance_demo_12_05'::regclass;

-- @block 5: Ukloni privremenu tabelu pre zatvaranja sesije
DROP TABLE maintenance_demo_12_05;
