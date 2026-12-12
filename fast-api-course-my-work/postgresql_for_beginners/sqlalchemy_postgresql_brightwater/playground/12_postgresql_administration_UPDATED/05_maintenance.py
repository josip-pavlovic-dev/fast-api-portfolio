from __future__ import annotations

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL, Connection
from sqlalchemy.orm import Session
from sqlalchemy.pool import NullPool
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal


def verify_brightwater_connection(session: Session) -> dict[str, object]:
    identity = session.execute(text("""
            SELECT
                current_database() AS database_name,
                current_setting('port') AS server_port,
                (current_setting('server_version_num')::integer / 10000)
                    AS server_major_version,
                current_setting('transaction_read_only') AS transaction_read_only,
                current_setting('transaction_isolation') AS transaction_isolation
            """)).mappings().one()
    if (
        identity["database_name"] != "brightwater_postgresql_practice"
        or identity["server_port"] != "5433"
        or identity["server_major_version"] != 19
        or identity["transaction_read_only"] != "on"
        or identity["transaction_isolation"] != "repeatable read"
    ):
        raise RuntimeError(
            "Neočekivana Brightwater konekcija ili režim transakcije: "
            f"{dict(identity)}"
        )
    return dict(identity)


def inspect_brightwater_maintenance() -> None:
    with SessionLocal() as session:
        session.execute(
            text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        )
        identity = verify_brightwater_connection(session)
        settings = session.execute(text("""
                SELECT name, setting, unit
                FROM pg_settings
                WHERE name IN (
                    'autovacuum',
                    'track_counts',
                    'autovacuum_vacuum_threshold',
                    'autovacuum_vacuum_scale_factor',
                    'autovacuum_vacuum_max_threshold',
                    'autovacuum_analyze_threshold',
                    'autovacuum_analyze_scale_factor',
                    'autovacuum_freeze_max_age'
                )
                ORDER BY name
                """)).mappings().all()
        table_stats = session.execute(text("""
                SELECT
                    schemaname,
                    relname AS table_name,
                    n_live_tup AS estimated_live_rows,
                    n_dead_tup AS estimated_dead_rows,
                    n_mod_since_analyze AS modifications_since_analyze,
                    last_autovacuum,
                    last_autoanalyze,
                    pg_size_pretty(pg_total_relation_size(relid)) AS total_size
                FROM pg_stat_user_tables
                WHERE schemaname = 'public'
                ORDER BY pg_total_relation_size(relid) DESC, relname
                """)).mappings().all()
        vacuum_progress = session.execute(text("""
                SELECT
                    pid,
                    relid::regclass AS relation_name,
                    phase,
                    heap_blks_scanned,
                    heap_blks_total,
                    heap_blks_vacuumed
                FROM pg_stat_progress_vacuum
                WHERE datname = current_database()
                ORDER BY pid
                """)).mappings().all()

    print("Brightwater connection:", identity)
    print("Vacuum/autovacuum settings:", [dict(row) for row in settings])
    print("Estimated table maintenance statistics:")
    for row in table_stats:
        print(dict(row))
    print("Vacuum processes currently visible:", [dict(row) for row in vacuum_progress])


def relation_snapshot(connection: Connection) -> dict[str, int | str]:
    row = connection.execute(text("""
            SELECT
                relation.reltuples::bigint AS planner_estimated_rows,
                pg_size_pretty(pg_relation_size(relation.oid)) AS heap_size,
                pg_size_pretty(pg_total_relation_size(relation.oid))
                    AS total_relation_size
            FROM pg_class AS relation
            WHERE relation.oid = 'pg_temp.maintenance_demo_12_05'::regclass
            """)).mappings().one()
    return {
        "planner_estimated_rows": int(row["planner_estimated_rows"]),
        "heap_size": str(row["heap_size"]),
        "total_relation_size": str(row["total_relation_size"]),
    }


def run_temp_maintenance_demo() -> None:
    database_url = URL.create(
        "postgresql+psycopg",
        database="sql_learning",
        query={"host": "/var/run/postgresql", "port": "5433"},
    )
    engine = create_engine(database_url, poolclass=NullPool, pool_pre_ping=True)
    try:
        with engine.connect() as connection:
            connection = connection.execution_options(isolation_level="AUTOCOMMIT")
            identity = connection.execute(text("""
                    SELECT
                        current_database() AS database_name,
                        current_setting('port') AS server_port,
                        (current_setting('server_version_num')::integer / 10000)
                            AS server_major_version,
                        current_setting('transaction_read_only') AS transaction_read_only
                    """)).mappings().one()
            if (
                identity["database_name"] != "sql_learning"
                or identity["server_port"] != "5433"
                or identity["server_major_version"] != 19
                or identity["transaction_read_only"] != "off"
            ):
                raise RuntimeError(
                    "TEMP maintenance demo zahteva sql_learning na PostgreSQL 19 "
                    f"portu 5433 u read-write režimu; dobijeno {dict(identity)}."
                )

            connection.exec_driver_sql("""
                CREATE TEMP TABLE maintenance_demo_12_05 (
                    id integer PRIMARY KEY,
                    payload text NOT NULL
                ) ON COMMIT PRESERVE ROWS
                """)
            connection.exec_driver_sql("""
                INSERT INTO maintenance_demo_12_05 (id, payload)
                SELECT generated_id, repeat('x', 100)
                FROM generate_series(1, 1000) AS generated_id
                """)
            connection.exec_driver_sql("ANALYZE maintenance_demo_12_05")
            initial_rows = int(
                connection.execute(
                    text("SELECT count(*) FROM pg_temp.maintenance_demo_12_05")
                ).scalar_one()
            )
            initial_snapshot = relation_snapshot(connection)

            delete_result = connection.execute(text("""
                    DELETE FROM maintenance_demo_12_05
                    WHERE id <= 900
                    """))
            if delete_result.rowcount is None:
                raise RuntimeError("PostgreSQL nije vratio broj obrisanih TEMP redova.")
            deleted_rows = delete_result.rowcount
            before_vacuum = relation_snapshot(connection)

            connection.exec_driver_sql("VACUUM maintenance_demo_12_05")
            connection.exec_driver_sql("ANALYZE maintenance_demo_12_05")
            final_rows = int(
                connection.execute(
                    text("SELECT count(*) FROM pg_temp.maintenance_demo_12_05")
                ).scalar_one()
            )
            after_vacuum = relation_snapshot(connection)
            connection.exec_driver_sql("DROP TABLE maintenance_demo_12_05")
    finally:
        engine.dispose()

    print("sql_learning TEMP connection:", dict(identity))
    print("Rows after initial ANALYZE:", initial_rows, initial_snapshot)
    print("Rows deleted:", deleted_rows)
    print("Catalog estimate before VACUUM:", before_vacuum)
    print("Rows after VACUUM and ANALYZE:", final_rows, after_vacuum)


def main() -> None:
    inspect_brightwater_maintenance()
    run_temp_maintenance_demo()


if __name__ == "__main__":
    main()
