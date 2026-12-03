from collections.abc import Sequence
from typing import Any

from sqlalchemy import create_engine, text
from sqlalchemy.engine import Row
from sqlalchemy_brightwater.db.database import SessionLocal, practice_database


def print_plan(label: str, rows: Sequence[Row[Any]]) -> None:
    print(label)
    for row in rows:
        print(tuple(row))


def main() -> None:
    with SessionLocal() as session:
        customer_count = (
            session.execute(text("SELECT COUNT(*) AS customer_count FROM customers"))
            .one()
            .customer_count
        )
        order_count = (
            session.execute(text("SELECT COUNT(*) AS order_count FROM orders"))
            .one()
            .order_count
        )
        print("Brightwater counts:", customer_count, order_count)

        customer_250_before = session.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM orders
                WHERE customer_id = :customer_id
                """),
            {"customer_id": 250},
        ).all()
        print_plan("Customer 250 plan before index:", customer_250_before)

        email_before = session.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM customers
                WHERE LOWER(email) = :email
                """),
            {"email": "leo.adams3@example.com"},
        ).all()
        print_plan("LOWER(email) plan before expression index:", email_before)

        date_before = session.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM orders
                WHERE order_date >= :start
                  AND order_date < :end
                """),
            {
                "start": "2026-01-01",
                "end": "2026-02-01",
            },
        ).all()
        print_plan("January date-range plan before index:", date_before)

    memory_engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"uri": True},
    )
    source_uri = practice_database.as_uri() + "?mode=ro"

    with memory_engine.connect() as connection:
        connection.exec_driver_sql(
            f"ATTACH DATABASE '{source_uri}' AS brightwater_source"
        )

        connection.exec_driver_sql("DROP TABLE IF EXISTS main.customers")
        connection.exec_driver_sql("""
            CREATE TABLE main.customers (
                customer_id INTEGER PRIMARY KEY,
                first_name TEXT NOT NULL,
                last_name TEXT NOT NULL,
                email TEXT,
                phone TEXT,
                city TEXT,
                state TEXT,
                joined_on TEXT NOT NULL,
                loyalty_tier TEXT
            )
            """)
        connection.exec_driver_sql(
            "INSERT INTO main.customers " "SELECT * FROM brightwater_source.customers"
        )

        connection.exec_driver_sql("DROP TABLE IF EXISTS main.orders")
        connection.exec_driver_sql("""
            CREATE TABLE main.orders (
                order_id INTEGER PRIMARY KEY,
                customer_id INTEGER,
                store_id INTEGER,
                channel TEXT NOT NULL,
                order_date TEXT NOT NULL,
                status TEXT NOT NULL,
                shipped_date TEXT
            )
            """)
        connection.exec_driver_sql(
            "INSERT INTO main.orders " "SELECT * FROM brightwater_source.orders"
        )
        connection.commit()
        connection.exec_driver_sql("DETACH DATABASE brightwater_source")

        customer_250_count = (
            connection.execute(
                text("""
                SELECT COUNT(*) AS customer_count
                FROM main.orders
                WHERE customer_id = :customer_id
                """),
                {"customer_id": 250},
            )
            .one()
            .customer_count
        )
        print("Customer 250 orders:", customer_250_count)

        leo_count = (
            connection.execute(
                text("""
                SELECT COUNT(*) AS leo_count
                FROM main.customers
                WHERE LOWER(email) = :email
                """),
                {"email": "leo.adams3@example.com"},
            )
            .one()
            .leo_count
        )
        print("Leo lower-email matches:", leo_count)

        january_count = (
            connection.execute(
                text("""
                SELECT COUNT(*) AS january_count
                FROM main.orders
                WHERE order_date >= :start
                  AND order_date < :end
                """),
                {
                    "start": "2026-01-01",
                    "end": "2026-02-01",
                },
            )
            .one()
            .january_count
        )
        print("January 2026 orders:", january_count)

        connection.exec_driver_sql("""
            CREATE INDEX IF NOT EXISTS idx_orders_customer
            ON orders(customer_id)
            """)
        customer_250_after = connection.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM main.orders
                WHERE customer_id = :customer_id
                """),
            {"customer_id": 250},
        ).all()
        print_plan("Customer 250 plan after index:", customer_250_after)

        connection.exec_driver_sql("""
            CREATE INDEX IF NOT EXISTS idx_customers_email
            ON customers(email)
            """)
        email_plain_after = connection.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM main.customers
                WHERE email = :email
                """),
            {"email": "leo.adams3@example.com"},
        ).all()
        print_plan("Plain email plan after ordinary index:", email_plain_after)

        email_lower_still = connection.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM main.customers
                WHERE LOWER(email) = :email
                """),
            {"email": "leo.adams3@example.com"},
        ).all()
        print_plan("LOWER(email) plan with only ordinary index:", email_lower_still)

        connection.exec_driver_sql("""
            CREATE INDEX IF NOT EXISTS idx_customers_email_lower
            ON customers(LOWER(email))
            """)
        email_expression_after = connection.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM main.customers
                WHERE LOWER(email) = :email
                """),
            {"email": "leo.adams3@example.com"},
        ).all()
        print_plan("LOWER(email) plan after expression index:", email_expression_after)

        connection.exec_driver_sql("""
            CREATE INDEX IF NOT EXISTS idx_orders_order_date
            ON orders(order_date)
            """)
        date_after = connection.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM main.orders
                WHERE order_date >= :start
                  AND order_date < :end
                """),
            {
                "start": "2026-01-01",
                "end": "2026-02-01",
            },
        ).all()
        print_plan("January date-range plan after index:", date_after)

        date_function_plan = connection.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM main.orders
                WHERE strftime('%Y-%m', order_date) = :month
                """),
            {"month": "2026-01"},
        ).all()
        print_plan("strftime(date) plan with ordinary date index:", date_function_plan)

        connection.exec_driver_sql("""
            CREATE INDEX IF NOT EXISTS idx_orders_customer_date
            ON orders(customer_id, order_date)
            """)
        composite_plan = connection.execute(
            text("""
                EXPLAIN QUERY PLAN
                SELECT *
                FROM main.orders
                WHERE customer_id = :customer_id
                ORDER BY order_date
                """),
            {"customer_id": 250},
        ).all()
        print_plan("Composite customer/date plan:", composite_plan)

    memory_engine.dispose()


if __name__ == "__main__":
    main()
