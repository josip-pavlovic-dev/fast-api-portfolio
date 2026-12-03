import sqlite3
from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL, Connection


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


def sqlite_pragmas(connection: Connection) -> dict[str, int]:
    page_count = int(connection.execute(text("PRAGMA page_count")).scalar_one())
    page_size = int(connection.execute(text("PRAGMA page_size")).scalar_one())
    freelist_count = int(connection.execute(text("PRAGMA freelist_count")).scalar_one())

    return {
        "page_count": page_count,
        "page_size": page_size,
        "bytes": page_count * page_size,
        "freelist_count": freelist_count,
    }


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    source_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "brightwater.db"
    )
    maintenance_dir = course_dir / "playground" / "maintenance" / "12_05"
    maintenance_dir.mkdir(parents=True, exist_ok=True)

    old_data_copy = maintenance_dir / "brightwater_maintenance.db"
    cancelled_copy = maintenance_dir / "brightwater_cancelled.db"

    copy_database(source_db, old_data_copy)
    copy_database(source_db, cancelled_copy)

    old_engine = create_engine(
        URL.create(
            "sqlite+pysqlite",
            database=str(old_data_copy),
        )
    )

    with old_engine.connect() as connection:
        before = sqlite_pragmas(connection)
        before_2026_orders = connection.execute(
            text("""
                SELECT COUNT(*)
                FROM orders
                WHERE order_date < :cutoff
                """),
            {"cutoff": "2026-01-01"},
        ).scalar_one()
        before_2026_items = connection.execute(
            text("""
                SELECT COUNT(*)
                FROM order_items
                WHERE order_id IN (
                    SELECT order_id
                    FROM orders
                    WHERE order_date < :cutoff
                )
                """),
            {"cutoff": "2026-01-01"},
        ).scalar_one()

    with old_engine.begin() as connection:
        connection.exec_driver_sql("PRAGMA foreign_keys=ON")
        connection.execute(
            text("""
                DELETE FROM order_items
                WHERE order_id IN (
                    SELECT order_id
                    FROM orders
                    WHERE order_date < :cutoff
                )
                """),
            {"cutoff": "2026-01-01"},
        )
        connection.execute(
            text("""
                DELETE FROM orders
                WHERE order_date < :cutoff
                """),
            {"cutoff": "2026-01-01"},
        )

    with old_engine.connect() as connection:
        after_delete = sqlite_pragmas(connection)

    with old_engine.connect() as connection:
        connection.exec_driver_sql("VACUUM")

    with old_engine.begin() as connection:
        connection.exec_driver_sql("ANALYZE")
        connection.exec_driver_sql("PRAGMA optimize")
        after_vacuum = sqlite_pragmas(connection)
        integrity = connection.execute(text("PRAGMA integrity_check")).scalars().all()
        foreign_key_errors = connection.execute(text("""
                SELECT COUNT(*)
                FROM pragma_foreign_key_check
                """)).scalar_one()
        stat1_rows = connection.execute(text("""
                SELECT tbl, idx, stat
                FROM sqlite_stat1
                ORDER BY tbl, idx
                """)).mappings().all()

    old_engine.dispose()

    cancelled_engine = create_engine(
        URL.create(
            "sqlite+pysqlite",
            database=str(cancelled_copy),
        )
    )

    with cancelled_engine.connect() as connection:
        cancelled_before = sqlite_pragmas(connection)
        cancelled_orders = connection.execute(
            text("""
                SELECT COUNT(*)
                FROM orders
                WHERE status = :status
                """),
            {"status": "Cancelled"},
        ).scalar_one()
        cancelled_items = connection.execute(
            text("""
                SELECT COUNT(*)
                FROM order_items
                WHERE order_id IN (
                    SELECT order_id
                    FROM orders
                    WHERE status = :status
                )
                """),
            {"status": "Cancelled"},
        ).scalar_one()

    with cancelled_engine.begin() as connection:
        connection.exec_driver_sql("PRAGMA foreign_keys=ON")
        connection.execute(
            text("""
                DELETE FROM order_items
                WHERE order_id IN (
                    SELECT order_id
                    FROM orders
                    WHERE status = :status
                )
                """),
            {"status": "Cancelled"},
        )
        connection.execute(
            text("""
                DELETE FROM orders
                WHERE status = :status
                """),
            {"status": "Cancelled"},
        )

    with cancelled_engine.connect() as connection:
        connection.exec_driver_sql("VACUUM")
        cancelled_after = sqlite_pragmas(connection)

    cancelled_engine.dispose()

    print("Before maintenance:", before)
    print("Before-2026 orders:", before_2026_orders)
    print("Before-2026 order items:", before_2026_items)
    print("After DELETE:", after_delete)
    print("After VACUUM:", after_vacuum)
    print("File size after VACUUM:", old_data_copy.stat().st_size)
    print("Integrity:", integrity)
    print("Foreign-key errors:", foreign_key_errors)
    print("sqlite_stat1 rows:")
    for row in stat1_rows:
        print(dict(row))

    print("Cancelled exercise before:", cancelled_before)
    print("Cancelled orders:", cancelled_orders)
    print("Cancelled order items:", cancelled_items)
    print("Cancelled exercise after VACUUM:", cancelled_after)
    print("Cancelled file size:", cancelled_copy.stat().st_size)


if __name__ == "__main__":
    main()
