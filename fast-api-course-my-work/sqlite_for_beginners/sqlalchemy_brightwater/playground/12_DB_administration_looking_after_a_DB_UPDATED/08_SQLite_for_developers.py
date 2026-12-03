from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    practice_db = course_dir / "playground" / "databases" / "brightwater_practice.db"
    if not practice_db.exists():
        raise FileNotFoundError(f"Nedostaje Brightwater radna kopija: {practice_db}")

    readonly_url = URL.create(
        "sqlite+pysqlite",
        database=practice_db.as_uri(),
        query={"mode": "ro", "uri": "true"},
    )
    readonly_engine = create_engine(readonly_url)

    with readonly_engine.connect() as connection:
        customer_42 = (
            connection.execute(
                text("""
                SELECT customer_id, first_name, last_name, city
                FROM customers
                WHERE customer_id = :customer_id
                """),
                {"customer_id": 42},
            )
            .mappings()
            .one()
        )

        customer_7 = (
            connection.execute(
                text("""
                SELECT customer_id, first_name, last_name, city
                FROM customers
                WHERE customer_id = :customer_id
                """),
                {"customer_id": 7},
            )
            .mappings()
            .one()
        )

        smith_count = connection.execute(
            text("""
                SELECT COUNT(*) AS smith_count
                FROM customers
                WHERE last_name = :surname
                """),
            {"surname": "Smith"},
        ).scalar_one()

        injection_count = connection.execute(
            text("""
                SELECT COUNT(*) AS parameter_count
                FROM customers
                WHERE last_name = :surname
                """),
            {"surname": "Smith' OR '1'='1"},
        ).scalar_one()

    readonly_engine.dispose()

    print("Customer 42:", dict(customer_42))
    print("Customer 7:", dict(customer_7))
    print("Smith count:", smith_count)
    print("Injection parameter count:", injection_count)

    memory_engine = create_engine("sqlite+pysqlite:///:memory:")

    with memory_engine.begin() as connection:
        connection.exec_driver_sql("PRAGMA foreign_keys = ON")
        connection.exec_driver_sql("PRAGMA busy_timeout = 5000")

        connection.exec_driver_sql("""
            CREATE TABLE batch_items (
                id INTEGER PRIMARY KEY,
                value INTEGER NOT NULL
            )
            """)

        connection.exec_driver_sql("""
            WITH RECURSIVE n(i) AS (
                VALUES(1)
                UNION ALL
                SELECT i + 1
                FROM n
                WHERE i < 1000
            )
            INSERT INTO batch_items(id, value)
            SELECT i, i * 10
            FROM n
            """)

        batch_count = connection.execute(text("""
                SELECT COUNT(*) AS batch_rows,
                       SUM(value) AS batch_sum
                FROM batch_items
                """)).mappings().one()

        connection.exec_driver_sql("""
            CREATE TABLE test_items (
                id INTEGER PRIMARY KEY,
                value INTEGER NOT NULL
            )
            """)
        new_id = connection.execute(
            text("""
                INSERT INTO test_items(value)
                VALUES (:value)
                RETURNING id
                """),
            {"value": 10},
        ).scalar_one()

        foreign_key_errors = connection.execute(text("""
                SELECT COUNT(*) AS foreign_key_errors
                FROM pragma_foreign_key_check
                """)).scalar_one()

    memory_engine.dispose()

    print("Batch:", dict(batch_count))
    print("RETURNING ID:", new_id)
    print("Foreign-key errors:", foreign_key_errors)


if __name__ == "__main__":
    main()
