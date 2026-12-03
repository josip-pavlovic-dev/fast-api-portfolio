import sqlite3
from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.exc import OperationalError


def copy_database(source: Path, destination: Path) -> None:
    if destination.exists():
        destination.unlink()

    source_connection = sqlite3.connect(
        source.as_uri() + "?mode=ro",
        uri=True,
    )
    destination_connection = sqlite3.connect(destination)
    try:
        source_connection.backup(destination_connection)
    finally:
        destination_connection.close()
        source_connection.close()


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    source_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "brightwater.db"
    )
    settings_dir = course_dir / "playground" / "settings" / "12_07"
    settings_dir.mkdir(parents=True, exist_ok=True)

    settings_db = settings_dir / "brightwater_settings.db"
    copy_database(source_db, settings_db)

    engine = create_engine(
        URL.create(
            "sqlite+pysqlite",
            database=str(settings_db),
        )
    )

    with engine.connect() as connection:
        busy_timeout_before = connection.execute(
            text("PRAGMA busy_timeout")
        ).scalar_one()
        connection.exec_driver_sql("PRAGMA busy_timeout = 500")
        busy_timeout_after = connection.execute(
            text("PRAGMA busy_timeout")
        ).scalar_one()

        connection.exec_driver_sql("PRAGMA journal_mode = WAL")
        journal_mode = connection.execute(text("PRAGMA journal_mode")).scalar_one()
        connection.exec_driver_sql("PRAGMA locking_mode = NORMAL")
        locking_mode = connection.execute(text("PRAGMA locking_mode")).scalar_one()
        connection.exec_driver_sql("PRAGMA synchronous = NORMAL")
        synchronous = connection.execute(text("PRAGMA synchronous")).scalar_one()
        connection.exec_driver_sql("PRAGMA cache_size = -2000")
        cache_size = connection.execute(text("PRAGMA cache_size")).scalar_one()
        connection.exec_driver_sql("PRAGMA foreign_keys = ON")
        foreign_keys = connection.execute(text("PRAGMA foreign_keys")).scalar_one()

        customer_count = connection.execute(
            text("SELECT COUNT(*) FROM customers")
        ).scalar_one()
        order_count = connection.execute(
            text("SELECT COUNT(*) FROM orders")
        ).scalar_one()

    with engine.begin() as connection:
        connection.execute(
            text("""
                UPDATE stores
                SET sq_ft = sq_ft
                WHERE store_id = :store_id
                """),
            {"store_id": 1},
        )

        foreign_key_errors = connection.execute(text("""
                SELECT COUNT(*)
                FROM pragma_foreign_key_check
                """)).scalar_one()

    engine.dispose()

    print("Busy timeout before:", busy_timeout_before)
    print("Busy timeout after:", busy_timeout_after)
    print("Journal mode:", journal_mode)
    print("Locking mode:", locking_mode)
    print("Synchronous:", synchronous)
    print("Cache size:", cache_size)
    print("Foreign keys:", foreign_keys)
    print("Customer count:", customer_count)
    print("Order count:", order_count)
    print("Foreign-key errors:", foreign_key_errors)

    wal_file = Path(str(settings_db) + "-wal")
    shm_file = Path(str(settings_db) + "-shm")
    print("WAL file exists:", wal_file.exists())
    print("SHM file exists:", shm_file.exists())

    readonly_url = URL.create(
        "sqlite+pysqlite",
        database=settings_db.as_uri(),
        query={"mode": "ro", "uri": "true"},
    )
    readonly_engine = create_engine(readonly_url)

    with readonly_engine.connect() as connection:
        readonly_customer_count = connection.execute(
            text("SELECT COUNT(*) FROM customers")
        ).scalar_one()
        try:
            connection.execute(
                text("""
                    UPDATE customers
                    SET loyalty_tier = 'Gold'
                    WHERE customer_id = :customer_id
                    """),
                {"customer_id": 1},
            )
            readonly_update_error = "unexpected success"
        except OperationalError as exc:
            readonly_update_error = str(exc.orig)

    readonly_engine.dispose()

    print("Readonly customer count:", readonly_customer_count)
    print("Readonly update:", readonly_update_error)

    connection_1 = sqlite3.connect(settings_db, timeout=0.1)
    connection_2 = sqlite3.connect(settings_db, timeout=0.1)
    try:
        connection_1.execute("PRAGMA busy_timeout = 100")
        connection_2.execute("PRAGMA busy_timeout = 100")
        connection_1.execute("BEGIN IMMEDIATE")
        connection_1.execute("UPDATE stores SET sq_ft=sq_ft WHERE store_id=1")
        try:
            connection_2.execute("UPDATE stores SET sq_ft=sq_ft WHERE store_id=2")
            second_writer_result = "unexpected success"
        except sqlite3.OperationalError as exc:
            second_writer_result = str(exc)
        finally:
            connection_1.rollback()
    finally:
        connection_1.close()
        connection_2.close()

    print("Second writer result:", second_writer_result)

    query_only_connection = sqlite3.connect(":memory:")
    try:
        query_only_connection.execute("PRAGMA query_only = ON")
        query_only_connection.execute("CREATE TABLE test_table(id INTEGER)")
    except sqlite3.OperationalError as exc:
        query_only_result = str(exc)
    else:
        query_only_result = "unexpected success"
    finally:
        query_only_connection.close()

    print("Query-only create:", query_only_result)


if __name__ == "__main__":
    main()
