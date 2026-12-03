import shutil
import sqlite3
from pathlib import Path

from sqlalchemy import create_engine, text


def read_sql(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def execute_migration(connection: sqlite3.Connection, sql: str) -> None:
    sql_lines = [line for line in sql.splitlines() if not line.lstrip().startswith(".")]
    connection.executescript("\n".join(sql_lines))


def verify_database(connection: sqlite3.Connection) -> dict[str, object]:
    user_version = connection.execute("PRAGMA user_version").fetchone()[0]
    integrity = [
        row[0] for row in connection.execute("PRAGMA integrity_check").fetchall()
    ]
    foreign_key_errors = connection.execute(
        "SELECT COUNT(*) FROM pragma_foreign_key_check"
    ).fetchone()[0]
    table_info = connection.execute("PRAGMA table_info(gift_cards)").fetchall()
    column_names = {row[1] for row in table_info}
    select_columns = [
        "card_id",
        "customer_id",
        "card_code",
        "balance",
        "issued_on",
        "status",
    ]
    if "expires_on" in column_names:
        select_columns.append("expires_on")

    gift_cards = connection.execute(f"""
        SELECT {", ".join(select_columns)}
        FROM gift_cards
        ORDER BY card_id
        """).fetchall()

    return {
        "user_version": user_version,
        "integrity": integrity,
        "foreign_key_errors": foreign_key_errors,
        "table_info": table_info,
        "gift_cards": gift_cards,
    }


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    source_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "brightwater.db"
    )
    migrations_dir = course_dir / "playground" / "migrations" / "12_06"
    migrations_dir.mkdir(parents=True, exist_ok=True)

    test_db = migrations_dir / "gift_cards_migration_python.db"
    if test_db.exists():
        test_db.unlink()

    shutil.copy2(source_db, test_db)

    setup_sql = read_sql(migrations_dir / "gift_cards_setup.sql")
    migration_001_sql = read_sql(migrations_dir / "migration_001.sql")
    migration_002_sql = read_sql(migrations_dir / "migration_002.sql")

    connection = sqlite3.connect(test_db)
    try:
        execute_migration(connection, setup_sql)
        print(
            "After setup:",
            verify_database(connection),
        )

        execute_migration(connection, migration_001_sql)
        print(
            "After migration 001:",
            verify_database(connection),
        )

        execute_migration(connection, migration_002_sql)
        final_state = verify_database(connection)
        print(
            "After migration 002:",
            final_state,
        )

        try:
            execute_migration(connection, migration_001_sql)
        except sqlite3.IntegrityError as exc:
            print("Repeat migration 001 guard:", exc)
        else:
            raise RuntimeError("Migration 001 guard nije uspio da odbije ponavljanje")

        try:
            execute_migration(connection, migration_002_sql)
        except sqlite3.IntegrityError as exc:
            print("Repeat migration 002 guard:", exc)
        else:
            raise RuntimeError("Migration 002 guard nije uspio da odbije ponavljanje")

        try:
            connection.execute("BEGIN")
            connection.execute(
                """
                INSERT INTO gift_cards(
                    card_id,
                    customer_id,
                    card_code,
                    balance,
                    issued_on,
                    status,
                    expires_on
                ) VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    4,
                    12,
                    "BW-GC-INVALID",
                    10,
                    "2026-12-03",
                    "Unknown",
                    "2028-12-03",
                ),
            )
            connection.commit()
        except sqlite3.IntegrityError as exc:
            connection.rollback()
            print("Invalid status check:", exc)
        else:
            raise RuntimeError("Status CHECK nije odbio nevalidnu vrednost")

        print(
            "Final verification:",
            verify_database(connection),
        )
    finally:
        connection.close()

    engine = create_engine(f"sqlite+pysqlite:///{test_db}")
    try:
        with engine.connect() as session_connection:
            sqlalchemy_user_version = session_connection.execute(
                text("PRAGMA user_version")
            ).scalar_one()
            sqlalchemy_integrity = (
                session_connection.execute(text("PRAGMA integrity_check"))
                .scalars()
                .all()
            )
            sqlalchemy_foreign_key_errors = session_connection.execute(text("""
                    SELECT COUNT(*)
                    FROM pragma_foreign_key_check
                    """)).scalar_one()
            sqlalchemy_card_count = session_connection.execute(
                text("SELECT COUNT(*) FROM gift_cards")
            ).scalar_one()

        print("SQLAlchemy user_version:", sqlalchemy_user_version)
        print("SQLAlchemy integrity:", sqlalchemy_integrity)
        print(
            "SQLAlchemy foreign_key_errors:",
            sqlalchemy_foreign_key_errors,
        )
        print("SQLAlchemy gift_cards:", sqlalchemy_card_count)
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
