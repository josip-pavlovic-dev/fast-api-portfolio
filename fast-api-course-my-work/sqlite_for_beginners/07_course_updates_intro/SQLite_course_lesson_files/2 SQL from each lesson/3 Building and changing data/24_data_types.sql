-- SQLite for Beginners - Data types, type affinity and STRICT tables (queries)
-- Open brightwater.db in DB Browser (Execute SQL tab) or sqlite3, then run one query at a time.

-- TYPEOF
SELECT typeof(42), typeof(4.2), typeof('42'), typeof(NULL), typeof(x'00');

-- AFFINITY
CREATE TEMP TABLE t_loose (n INTEGER);
INSERT INTO t_loose VALUES (1), ('2'), ('three');
SELECT n, typeof(n) FROM t_loose;

-- STRICT
CREATE TEMP TABLE t_strict (n INTEGER) STRICT;
INSERT INTO t_strict VALUES ('three');
