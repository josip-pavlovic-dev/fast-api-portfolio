import sqlite3
from datetime import datetime
from pathlib import Path

from sqlalchemy import text
from sqlalchemy_brightwater.db.database import SessionLocal, practice_database


def verify_sqlite_database(path: Path) -> dict[str, object]:
    connection = sqlite3.connect(path)
    try:
        integrity = connection.execute("PRAGMA integrity_check").fetchone()[0]
        customer_count = connection.execute(
            "SELECT COUNT(*) FROM customers"
        ).fetchone()[0]
        order_count = connection.execute("SELECT COUNT(*) FROM orders").fetchone()[0]
        product_count = connection.execute("SELECT COUNT(*) FROM products").fetchone()[
            0
        ]
        store_count = connection.execute("SELECT COUNT(*) FROM stores").fetchone()[0]
        latest_order = connection.execute(
            "SELECT MAX(order_date) FROM orders"
        ).fetchone()[0]
        foreign_key_rows = connection.execute("PRAGMA foreign_key_check").fetchall()
        return {
            "integrity": integrity,
            "customers": customer_count,
            "orders": order_count,
            "products": product_count,
            "stores": store_count,
            "latest_order": latest_order,
            "foreign_key_rows": foreign_key_rows,
        }
    finally:
        connection.close()


def sqlite_string(value: Path) -> str:
    return "'" + str(value).replace("'", "''") + "'"


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    backup_dir = course_dir / "playground" / "backups" / "12_03"
    backup_dir.mkdir(parents=True, exist_ok=True)

    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    backup_path = backup_dir / f"brightwater_python_backup_{timestamp}.db"
    vacuum_path = backup_dir / f"brightwater_python_vacuum_{timestamp}.db"
    dump_path = backup_dir / f"brightwater_python_dump_{timestamp}.sql"
    restore_backup_path = (
        backup_dir / f"brightwater_python_restore_backup_{timestamp}.db"
    )
    restore_dump_path = backup_dir / f"brightwater_python_restore_dump_{timestamp}.db"

    with SessionLocal() as session:
        integrity = session.execute(text("PRAGMA integrity_check")).scalar_one()
        customers = session.execute(text("SELECT COUNT(*) FROM customers")).scalar_one()
        orders = session.execute(text("SELECT COUNT(*) FROM orders")).scalar_one()
        products = session.execute(text("SELECT COUNT(*) FROM products")).scalar_one()
        stores = session.execute(text("SELECT COUNT(*) FROM stores")).scalar_one()
        latest_order = session.execute(
            text("SELECT MAX(order_date) FROM orders")
        ).scalar_one()

    print("Live Brightwater verification:")
    print(
        "integrity:",
        integrity,
        "customers:",
        customers,
        "orders:",
        orders,
        "products:",
        products,
        "stores:",
        stores,
        "latest_order:",
        latest_order,
    )

    source_uri = practice_database.as_uri() + "?mode=ro"
    source = sqlite3.connect(source_uri, uri=True)
    try:
        backup_destination = sqlite3.connect(backup_path)
        try:
            source.backup(backup_destination)
        finally:
            backup_destination.close()

        source.execute(f"VACUUM INTO {sqlite_string(vacuum_path)}")

        dump_text = "\n".join(source.iterdump())
        dump_path.write_text(dump_text, encoding="utf-8")
    finally:
        source.close()

    backup_source = sqlite3.connect(
        backup_path.as_uri() + "?mode=ro",
        uri=True,
    )
    restore_from_backup = sqlite3.connect(restore_backup_path)
    try:
        backup_source.backup(restore_from_backup)
    finally:
        restore_from_backup.close()
        backup_source.close()

    dump_restore = sqlite3.connect(restore_dump_path)
    try:
        dump_restore.executescript(dump_text)
        dump_restore.commit()
    finally:
        dump_restore.close()

    vacuum_verification = verify_sqlite_database(vacuum_path)
    binary_restore_verification = verify_sqlite_database(restore_backup_path)
    dump_restore_verification = verify_sqlite_database(restore_dump_path)

    print("Backup:", backup_path)
    print("VACUUM INTO:", vacuum_path)
    print("Dump:", dump_path)
    print("Binary restore:", restore_backup_path)
    print("Dump restore:", restore_dump_path)
    print("VACUUM verification:", vacuum_verification)
    print(
        "Binary restore verification:",
        binary_restore_verification,
    )
    print(
        "Dump restore verification:",
        dump_restore_verification,
    )


if __name__ == "__main__":
    main()
