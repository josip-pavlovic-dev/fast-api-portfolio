import shutil
import sqlite3
from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

LOYALTY_QUERY = """
SELECT o.customer_id,
       SUM(
           oi.quantity
           * oi.unit_price
           * (1 - oi.discount)
       )
FROM orders AS o
JOIN order_items AS oi
  ON oi.order_id = o.order_id
WHERE o.customer_id IS NOT NULL
  AND o.status <> 'Cancelled'
  AND o.order_date >= :cutoff
GROUP BY o.customer_id
"""

LOYALTY_VIEW_SQL = """
CREATE VIEW v_loyalty_proposal AS
WITH c AS (
    SELECT
        o.customer_id,
        SUM(
            oi.quantity
            * oi.unit_price
            * (1 - oi.discount)
        ) AS spend
    FROM orders AS o
    JOIN order_items AS oi
      ON oi.order_id = o.order_id
    WHERE o.customer_id IS NOT NULL
      AND o.status <> 'Cancelled'
      AND o.order_date >= date('2026-10-31', '-12 months')
    GROUP BY o.customer_id
)
SELECT
    cu.customer_id,
    cu.first_name,
    cu.last_name,
    cu.loyalty_tier AS current_tier,
    CASE
        WHEN spend >= 4000 THEN 'Gold'
        WHEN spend >= 1500 THEN 'Silver'
        ELSE 'Bronze'
    END AS new_tier,
    ROUND(spend, 2) AS spend
FROM c
JOIN customers AS cu
  ON cu.customer_id = c.customer_id
"""


def vacuum_into(database_path: Path, backup_path: Path) -> None:
    backup_path.unlink(missing_ok=True)
    escaped_path = str(backup_path).replace("'", "''")

    with sqlite3.connect(database_path) as connection:
        connection.execute(f"VACUUM INTO '{escaped_path}'")


def remove_sidecars(database_path: Path) -> None:
    for suffix in ("-wal", "-shm"):
        Path(str(database_path) + suffix).unlink(missing_ok=True)


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    source_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "brightwater.db"
    )
    capstone_dir = course_dir / "playground" / "capstone" / "13_02"
    handover_db = capstone_dir / "brightwater_handover.db"
    before_backup = capstone_dir / "brightwater_before_loyalty.db"
    dated_backup = capstone_dir / "brightwater_2026_12_03.db"
    restore_db = capstone_dir / "brightwater_restore_check.db"

    if not source_db.exists():
        raise FileNotFoundError(f"Nedostaje Brightwater source baza: {source_db}")

    capstone_dir.mkdir(parents=True, exist_ok=True)

    for practice_file in (
        handover_db,
        before_backup,
        dated_backup,
        restore_db,
    ):
        practice_file.unlink(missing_ok=True)
        remove_sidecars(practice_file)

    remove_sidecars(handover_db)
    shutil.copy2(source_db, handover_db)

    vacuum_into(handover_db, before_backup)

    engine = create_engine(
        URL.create(
            "sqlite+pysqlite",
            database=str(handover_db),
        )
    )

    plan_statement = text("EXPLAIN QUERY PLAN " + LOYALTY_QUERY)

    with engine.connect() as connection:
        integrity_before = connection.exec_driver_sql("PRAGMA integrity_check").scalar()
        foreign_keys_before = (
            connection.exec_driver_sql("PRAGMA foreign_key_check").mappings().all()
        )
        user_version_before = connection.exec_driver_sql("PRAGMA user_version").scalar()
        row_counts_before = connection.execute(text("""
                SELECT
                    (SELECT COUNT(*) FROM customers) AS customers,
                    (SELECT COUNT(*) FROM orders) AS orders,
                    (SELECT COUNT(*) FROM order_items) AS order_items
            """)).mappings().one()
        plan_before = (
            connection.execute(
                plan_statement,
                {"cutoff": "2025-10-31"},
            )
            .mappings()
            .all()
        )

    with engine.begin() as connection:
        connection.exec_driver_sql("""
            CREATE INDEX IF NOT EXISTS idx_orders_cust_date
            ON orders(customer_id, order_date)
            """)
        connection.exec_driver_sql("ANALYZE")
        connection.exec_driver_sql("PRAGMA optimize")

    with engine.connect() as connection:
        plan_after = (
            connection.execute(
                plan_statement,
                {"cutoff": "2025-10-31"},
            )
            .mappings()
            .all()
        )

    with engine.connect() as connection:
        user_version = connection.exec_driver_sql("PRAGMA user_version").scalar()
        if user_version != 0:
            raise RuntimeError(
                "Migration 001 se može pokrenuti samo nad user_version 0"
            )

        connection.exec_driver_sql("PRAGMA foreign_keys = OFF")
        connection.rollback()
        connection.exec_driver_sql("PRAGMA legacy_alter_table = ON")
        connection.rollback()

        with connection.begin():
            connection.exec_driver_sql("""
                CREATE TEMP TABLE _guard (
                    v INTEGER,
                    CONSTRAINT "migration 001 already applied"
                    CHECK (v = 0)
                )
                """)
            connection.exec_driver_sql("""
                INSERT INTO _guard
                SELECT user_version
                FROM pragma_user_version
                """)

            connection.exec_driver_sql("DROP VIEW IF EXISTS v_loyalty_proposal")
            connection.exec_driver_sql(LOYALTY_VIEW_SQL)
            connection.exec_driver_sql("""
                CREATE TEMP TABLE tiers AS
                SELECT customer_id, new_tier
                FROM v_loyalty_proposal
                """)
            connection.exec_driver_sql("DROP VIEW v_loyalty_proposal")
            connection.exec_driver_sql("""
                CREATE TABLE customers_new (
                    customer_id INTEGER PRIMARY KEY,
                    first_name TEXT NOT NULL,
                    last_name TEXT NOT NULL,
                    email TEXT,
                    phone TEXT,
                    city TEXT,
                    state TEXT,
                    joined_on TEXT NOT NULL,
                    loyalty_tier TEXT,
                    new_tier TEXT CHECK (
                        new_tier IN ('Gold', 'Silver', 'Bronze')
                    )
                )
                """)
            connection.exec_driver_sql("""
                INSERT INTO customers_new
                SELECT
                    c.customer_id,
                    c.first_name,
                    c.last_name,
                    c.email,
                    c.phone,
                    c.city,
                    c.state,
                    c.joined_on,
                    c.loyalty_tier,
                    t.new_tier
                FROM customers AS c
                LEFT JOIN temp.tiers AS t
                  ON t.customer_id = c.customer_id
                """)
            connection.exec_driver_sql("DROP TABLE customers")
            connection.exec_driver_sql("ALTER TABLE customers_new RENAME TO customers")
            connection.exec_driver_sql(LOYALTY_VIEW_SQL)

            foreign_key_violations = (
                connection.exec_driver_sql("PRAGMA foreign_key_check").mappings().all()
            )
            if foreign_key_violations:
                raise RuntimeError(
                    f"Migration1 foreign-key check: {foreign_key_violations}"
                )

            connection.exec_driver_sql("PRAGMA user_version = 1")

        connection.exec_driver_sql("PRAGMA legacy_alter_table = OFF")
        connection.exec_driver_sql("PRAGMA foreign_keys = ON")

    with engine.connect() as connection:
        integrity_after = connection.exec_driver_sql("PRAGMA integrity_check").scalar()
        foreign_keys_after = (
            connection.exec_driver_sql("PRAGMA foreign_key_check").mappings().all()
        )
        user_version_after = connection.exec_driver_sql("PRAGMA user_version").scalar()
        row_counts_after = connection.execute(text("""
                SELECT
                    (SELECT COUNT(*) FROM customers) AS customers,
                    (SELECT COUNT(*) FROM orders) AS orders,
                    (SELECT COUNT(*) FROM order_items) AS order_items,
                    (SELECT COUNT(*) FROM v_loyalty_proposal) AS proposal_rows
            """)).mappings().one()
        tier_counts = connection.execute(text("""
                SELECT
                    COALESCE(CAST(new_tier AS TEXT), '(NULL)') AS new_tier,
                    COUNT(*) AS customers
                FROM customers
                GROUP BY new_tier
                ORDER BY new_tier
            """)).mappings().all()

    engine.dispose()

    vacuum_into(handover_db, dated_backup)

    with sqlite3.connect(handover_db) as source_connection:
        with sqlite3.connect(restore_db) as restore_connection:
            source_connection.backup(restore_connection)

    with sqlite3.connect(restore_db) as restore_connection:
        restore_integrity = restore_connection.execute(
            "PRAGMA integrity_check"
        ).fetchone()[0]
        restore_user_version = restore_connection.execute(
            "PRAGMA user_version"
        ).fetchone()[0]
        restore_counts = restore_connection.execute("""
            SELECT
                (SELECT COUNT(*) FROM customers),
                (SELECT COUNT(*) FROM orders),
                (SELECT COUNT(*) FROM order_items),
                (SELECT COUNT(*) FROM v_loyalty_proposal)
            """).fetchone()

    with sqlite3.connect(handover_db) as live_connection:
        journal_mode = live_connection.execute("PRAGMA journal_mode = WAL").fetchone()[
            0
        ]
        live_connection.execute("PRAGMA optimize")

    print("Safety backup:", before_backup)
    print("Integrity before:", integrity_before)
    print("Foreign-key violations before:", foreign_keys_before)
    print("User version before:", user_version_before)
    print("Row counts before:", dict(row_counts_before))
    print("Plan before:")
    for row in plan_before:
        print(dict(row))
    print("Plan after:")
    for row in plan_after:
        print(dict(row))
    print("Integrity after:", integrity_after)
    print("Foreign-key violations after:", foreign_keys_after)
    print("User version after:", user_version_after)
    print("Row counts after:", dict(row_counts_after))
    print("Tier counts:")
    for row in tier_counts:
        print(dict(row))
    print("Dated backup:", dated_backup)
    print("Restore integrity:", restore_integrity)
    print("Restore user version:", restore_user_version)
    print(
        "Restore counts " "(customers, orders, order_items, proposal_rows):",
        restore_counts,
    )
    print("Live journal mode:", journal_mode)
    print("Live database:", handover_db)


if __name__ == "__main__":
    main()
