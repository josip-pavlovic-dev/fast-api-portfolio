from __future__ import annotations

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL, Connection
from sqlalchemy.exc import IntegrityError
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


def inspect_brightwater_parameters() -> None:
    with SessionLocal() as session:
        session.execute(
            text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        )
        identity = verify_brightwater_connection(session)
        customers: dict[int, dict[str, object]] = {}
        for customer_id in (42, 7):
            row = (
                session.execute(
                    text("""
                    SELECT customer_id, first_name, last_name, city
                    FROM public.customers
                    WHERE customer_id = :customer_id
                    """),
                    {"customer_id": customer_id},
                )
                .mappings()
                .one()
            )
            customers[customer_id] = dict(row)

        smith_count = int(
            session.execute(
                text("""
                    SELECT count(*)
                    FROM public.customers
                    WHERE last_name = :surname
                    """),
                {"surname": "Smith"},
            ).scalar_one()
        )
        injection_count = int(
            session.execute(
                text("""
                    SELECT count(*)
                    FROM public.customers
                    WHERE last_name = :surname
                    """),
                {"surname": "Smith' OR '1'='1"},
            ).scalar_one()
        )

    if smith_count != 13 or injection_count != 0:
        raise RuntimeError(
            "Brightwater parametarski primer vratio je neočekivane brojeve: "
            f"Smith={smith_count}, injection_value={injection_count}."
        )
    print("Brightwater read-only connection:", identity)
    print("Customer 42:", customers[42])
    print("Customer 7:", customers[7])
    print("Smith count:", smith_count)
    print("Injection text as one bound value:", injection_count)


def verify_sql_learning_connection(connection: Connection) -> dict[str, object]:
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
            "Developer demo zahteva sql_learning PostgreSQL 19/5433 "
            f"u read-write režimu; dobijeno {dict(identity)}"
        )
    return dict(identity)


def run_temp_developer_demo() -> None:
    database_url = URL.create(
        "postgresql+psycopg",
        database="sql_learning",
        query={"host": "/var/run/postgresql", "port": "5433"},
    )
    engine = create_engine(
        database_url,
        poolclass=NullPool,
        pool_pre_ping=True,
    )
    try:
        with engine.connect() as connection:
            transaction = connection.begin()
            try:
                identity = verify_sql_learning_connection(connection)
                connection.exec_driver_sql("""
                    CREATE TEMP TABLE lesson_12_08_batch_items (
                        item_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
                        item_number integer NOT NULL UNIQUE,
                        amount integer NOT NULL CHECK (amount >= 0)
                    ) ON COMMIT DROP
                    """)
                connection.execute(
                    text("""
                        INSERT INTO lesson_12_08_batch_items (
                            item_number, amount
                        )
                        VALUES (:item_number, :amount)
                        """),
                    [
                        {
                            "item_number": item_number,
                            "amount": item_number * 10,
                        }
                        for item_number in range(1, 1001)
                    ],
                )
                batch_metrics = connection.execute(text("""
                        SELECT count(*) AS batch_rows, sum(amount) AS batch_sum
                        FROM lesson_12_08_batch_items
                        """)).mappings().one()
                if (
                    int(batch_metrics["batch_rows"]) != 1000
                    or int(batch_metrics["batch_sum"]) != 5_005_000
                ):
                    raise RuntimeError(
                        f"Batch provera nije prošla: {dict(batch_metrics)}"
                    )

                returned_item = (
                    connection.execute(
                        text("""
                        INSERT INTO lesson_12_08_batch_items (
                            item_number, amount
                        )
                        VALUES (:item_number, :amount)
                        RETURNING item_id, item_number
                        """),
                        {"item_number": 1001, "amount": 10_010},
                    )
                    .mappings()
                    .one()
                )
                if int(returned_item["item_number"]) != 1001:
                    raise RuntimeError(
                        f"RETURNING je vratio neočekivan red: {dict(returned_item)}"
                    )

                connection.exec_driver_sql("""
                    CREATE TEMP TABLE lesson_12_08_customers (
                        customer_id integer PRIMARY KEY
                    ) ON COMMIT DROP
                    """)
                connection.exec_driver_sql("""
                    CREATE TEMP TABLE lesson_12_08_orders (
                        order_id integer PRIMARY KEY,
                        customer_id integer NOT NULL
                            REFERENCES lesson_12_08_customers (customer_id)
                    ) ON COMMIT DROP
                    """)
                connection.execute(
                    text("""
                        INSERT INTO lesson_12_08_customers (customer_id)
                        VALUES (:customer_id)
                        """),
                    {"customer_id": 1},
                )
                connection.execute(
                    text("""
                        INSERT INTO lesson_12_08_orders (order_id, customer_id)
                        VALUES (:order_id, :customer_id)
                        """),
                    {"order_id": 1, "customer_id": 1},
                )

                try:
                    with connection.begin_nested():
                        connection.execute(
                            text("""
                                INSERT INTO lesson_12_08_orders (
                                    order_id, customer_id
                                )
                                VALUES (:order_id, :customer_id)
                                """),
                            {"order_id": 2, "customer_id": 999},
                        )
                except IntegrityError as error:
                    sqlstate = getattr(error.orig, "sqlstate", None)
                    if sqlstate != "23503":
                        raise
                    print("Expected foreign-key rejection; " f"SQLSTATE {sqlstate}.")
                else:
                    raise RuntimeError(
                        "Test nije uspeo: FK je prihvatio nepostojeći customer_id."
                    )

                valid_orders = int(
                    connection.execute(
                        text("SELECT count(*) FROM lesson_12_08_orders")
                    ).scalar_one()
                )
                if valid_orders != 1:
                    raise RuntimeError(
                        f"Očekivan je jedan validan red porudžbine, dobijeno {valid_orders}."
                    )

                print("sql_learning connection:", identity)
                print("Batch summary:", dict(batch_metrics))
                print("INSERT RETURNING:", dict(returned_item))
                print("Valid child rows after rejected FK insert:", valid_orders)

                transaction.rollback()
                temp_table_removed = connection.execute(text("""
                        SELECT to_regclass(
                            'pg_temp.lesson_12_08_batch_items'
                        ) IS NULL
                        """)).scalar_one()
                if not temp_table_removed:
                    raise RuntimeError("ROLLBACK nije uklonio privremenu batch tabelu.")
                print("TEMP objects removed by ROLLBACK:", temp_table_removed)
            finally:
                if transaction.is_active:
                    transaction.rollback()
                if connection.in_transaction():
                    connection.rollback()
    finally:
        engine.dispose()


def main() -> None:
    inspect_brightwater_parameters()
    run_temp_developer_demo()


if __name__ == "__main__":
    main()
