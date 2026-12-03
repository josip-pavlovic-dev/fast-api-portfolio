import shutil
import sqlite3
import subprocess
from pathlib import Path

from sqlalchemy import text
from sqlalchemy.engine import URL
from sqlalchemy_brightwater.db.database import SessionLocal


def read_only_engine_url(path: Path) -> URL:
    return URL.create(
        "sqlite+pysqlite",
        database=path.as_uri(),
        query={"mode": "ro", "uri": "true"},
    )


def verify_sqlite_database(path: Path) -> dict[str, object]:
    connection = sqlite3.connect(path)
    try:
        integrity_rows = [
            row[0] for row in connection.execute("PRAGMA integrity_check").fetchall()
        ]
        quick_rows = [
            row[0] for row in connection.execute("PRAGMA quick_check").fetchall()
        ]
        foreign_key_errors = connection.execute(
            "SELECT COUNT(*) FROM pragma_foreign_key_check"
        ).fetchone()[0]
        return {
            "integrity_check": integrity_rows,
            "quick_check": quick_rows,
            "foreign_key_errors": foreign_key_errors,
        }
    finally:
        connection.close()


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    lesson_files = course_dir / "07_course_updates_intro" / "SQLite_course_lesson_files"
    load_test_source = lesson_files / "brightwater_load_test.db"
    damaged_source = lesson_files / "brightwater_damaged.db"

    repair_dir = course_dir / "playground" / "health_repair" / "12_04"
    repair_dir.mkdir(parents=True, exist_ok=True)
    repaired_load_test = repair_dir / "brightwater_load_test_repair.db"
    damaged_copy = repair_dir / "brightwater_damaged_copy.db"
    recovered_sql = repair_dir / "recovered.sql"
    recovered_db = repair_dir / "brightwater_recovered.db"

    with SessionLocal() as session:
        quick = session.execute(text("PRAGMA quick_check")).scalars().all()
        integrity = session.execute(text("PRAGMA integrity_check")).scalars().all()
        foreign_key_errors = session.execute(text("""
                SELECT COUNT(*) AS foreign_key_errors
                FROM pragma_foreign_key_check
                """)).scalar_one()
        live_counts = session.execute(text("""
                SELECT
                    (SELECT COUNT(*) FROM customers) AS customers,
                    (SELECT COUNT(*) FROM orders) AS orders,
                    (SELECT COUNT(*) FROM products) AS products,
                    (SELECT COUNT(*) FROM stores) AS stores,
                    (SELECT MAX(order_date) FROM orders) AS latest_order
                """)).mappings().one()

    print("Live quick_check:", quick)
    print("Live integrity_check:", integrity)
    print("Live foreign_key_errors:", foreign_key_errors)
    print("Live critical counts:", dict(live_counts))

    load_test_uri = load_test_source.as_uri() + "?mode=ro"
    load_test = sqlite3.connect(load_test_uri, uri=True)
    try:
        load_test_quick = [
            row[0] for row in load_test.execute("PRAGMA quick_check").fetchall()
        ]
        load_test_integrity = [
            row[0] for row in load_test.execute("PRAGMA integrity_check").fetchall()
        ]
        load_test_fk_errors = load_test.execute("""
            SELECT *
            FROM pragma_foreign_key_check
            """).fetchall()
        load_test_order_items = load_test.execute(
            "SELECT COUNT(*) FROM order_items"
        ).fetchone()[0]
        load_test.execute("PRAGMA foreign_keys=ON")
        foreign_keys_after_enable = load_test.execute("PRAGMA foreign_keys").fetchone()[
            0
        ]
    finally:
        load_test.close()

    print("Load-test quick_check:", load_test_quick)
    print("Load-test integrity_check:", load_test_integrity)
    print("Load-test foreign_keys after ON:", foreign_keys_after_enable)
    print("Load-test foreign_key errors:", load_test_fk_errors)
    print("Load-test order_items:", load_test_order_items)

    if repaired_load_test.exists():
        repaired_load_test.unlink()

    source = sqlite3.connect(
        load_test_source.as_uri() + "?mode=ro",
        uri=True,
    )
    repair = sqlite3.connect(repaired_load_test)
    try:
        source.backup(repair)
    finally:
        repair.close()
        source.close()

    repair = sqlite3.connect(repaired_load_test)
    try:
        repair.execute("PRAGMA foreign_keys=ON")
        repair.execute("BEGIN")
        repair.execute(
            """
            DELETE FROM order_items
            WHERE product_id = :product_id
              AND NOT EXISTS (
                  SELECT 1
                  FROM products
                  WHERE product_id = :product_id
              )
            """,
            {"product_id": 61},
        )
        repair.commit()

        repaired_integrity = [
            row[0] for row in repair.execute("PRAGMA integrity_check").fetchall()
        ]
        repaired_fk_errors = repair.execute(
            "SELECT COUNT(*) FROM pragma_foreign_key_check"
        ).fetchone()[0]
        repaired_order_items = repair.execute(
            "SELECT COUNT(*) FROM order_items"
        ).fetchone()[0]
    finally:
        repair.close()

    print("Repaired load-test integrity_check:", repaired_integrity)
    print("Repaired load-test foreign_key_errors:", repaired_fk_errors)
    print("Repaired load-test order_items:", repaired_order_items)

    shutil.copy2(damaged_source, damaged_copy)

    recover_result = subprocess.run(
        ["sqlite3", str(damaged_copy), ".recover"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        check=False,
    )
    if recover_result.returncode != 0:
        raise RuntimeError(
            "SQLite .recover failed: " f"{recover_result.stderr.strip()}"
        )

    recovered_sql.write_text(
        recover_result.stdout,
        encoding="utf-8",
    )

    if recovered_db.exists():
        recovered_db.unlink()

    recovered = sqlite3.connect(recovered_db)
    try:
        sql_lines = [
            line
            for line in recover_result.stdout.splitlines()
            if not line.lstrip().startswith(".")
        ]
        recovered.executescript("\n".join(sql_lines))
        recovered.commit()

        recovered_integrity = [
            row[0] for row in recovered.execute("PRAGMA integrity_check").fetchall()
        ]
        recovered_fk_errors = recovered.execute(
            "SELECT COUNT(*) FROM pragma_foreign_key_check"
        ).fetchone()[0]
        recovered_counts = {
            "stores": recovered.execute("SELECT COUNT(*) FROM stores").fetchone()[0],
            "employees": recovered.execute("SELECT COUNT(*) FROM employees").fetchone()[
                0
            ],
            "categories": recovered.execute(
                "SELECT COUNT(*) FROM categories"
            ).fetchone()[0],
            "suppliers": recovered.execute("SELECT COUNT(*) FROM suppliers").fetchone()[
                0
            ],
            "products": recovered.execute("SELECT COUNT(*) FROM products").fetchone()[
                0
            ],
            "customers": recovered.execute("SELECT COUNT(*) FROM customers").fetchone()[
                0
            ],
            "orders": recovered.execute("SELECT COUNT(*) FROM orders").fetchone()[0],
            "order_items": recovered.execute(
                "SELECT COUNT(*) FROM order_items"
            ).fetchone()[0],
        }
    finally:
        recovered.close()

    print("Recovered integrity_check:", recovered_integrity)
    print("Recovered foreign_key_errors:", recovered_fk_errors)
    print("Recovered critical counts:", recovered_counts)


if __name__ == "__main__":
    main()
