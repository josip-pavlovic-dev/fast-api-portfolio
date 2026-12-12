from __future__ import annotations

from pathlib import Path

from alembic import command
from alembic.config import Config
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL, Connection
from sqlalchemy.exc import IntegrityError
from sqlalchemy.pool import NullPool

DEMO_SCHEMA = "migration_demo_12_06"
EXPECTED_REVISION = "1206_0002"
ALEMBIC_CONFIG_PATH = (
    Path(__file__).resolve().parent / "alembic_06_migrations" / "alembic.ini"
)


def verify_demo_connection(connection: Connection) -> dict[str, object]:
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
            "Alembic demo zahteva sql_learning na PostgreSQL 19 portu 5433 "
            f"u read-write režimu; dobijeno {dict(identity)}."
        )
    return dict(identity)


def create_baseline(connection: Connection) -> None:
    connection.exec_driver_sql("""
        CREATE TABLE customers_demo (
            customer_id integer PRIMARY KEY
        )
        """)
    connection.exec_driver_sql("""
        CREATE TABLE gift_cards_demo (
            card_id integer PRIMARY KEY,
            customer_id integer NOT NULL
                REFERENCES customers_demo (customer_id),
            card_code text NOT NULL UNIQUE,
            balance numeric(10, 2) NOT NULL DEFAULT 0
                CHECK (balance >= 0),
            issued_on date NOT NULL,
            status text NOT NULL DEFAULT 'Active'
        )
        """)
    connection.execute(
        text("INSERT INTO customers_demo (customer_id) VALUES (:customer_id)"),
        [
            {"customer_id": 12},
            {"customer_id": 48},
            {"customer_id": 101},
        ],
    )
    connection.execute(
        text("""
            INSERT INTO gift_cards_demo (
                card_id, customer_id, card_code, balance, issued_on, status
            )
            VALUES (
                :card_id, :customer_id, :card_code, :balance, :issued_on, :status
            )
            """),
        [
            {
                "card_id": 1,
                "customer_id": 12,
                "card_code": "DEMO-12-A",
                "balance": 100,
                "issued_on": "2025-01-15",
                "status": "Frozen",
            },
            {
                "card_id": 2,
                "customer_id": 48,
                "card_code": "DEMO-48-A",
                "balance": 25,
                "issued_on": "2025-02-20",
                "status": "Active",
            },
            {
                "card_id": 3,
                "customer_id": 101,
                "card_code": "DEMO-101-A",
                "balance": 75,
                "issued_on": "2025-03-10",
                "status": "Active",
            },
        ],
    )


def verify_status_constraint(connection: Connection) -> None:
    try:
        with connection.begin_nested():
            connection.execute(text("""
                INSERT INTO gift_cards_demo (
                    card_id,
                    customer_id,
                    card_code,
                    balance,
                    issued_on,
                    status,
                    expires_on
                )
                VALUES (
                    4,
                    12,
                    'DEMO-INVALID-STATUS',
                    10.00,
                    DATE '2025-04-01',
                    'Pending',
                    DATE '2027-04-01'
                )
                """))
    except IntegrityError as error:
        if getattr(error.orig, "sqlstate", None) != "23514":
            raise
        print("Očekivani rezultat: CHECK constraint je odbio status Pending.")
    else:
        raise RuntimeError(
            "Test nije uspeo: CHECK constraint je prihvatio nepoznat status."
        )


def run_migration_demo() -> None:
    database_url = URL.create(
        "postgresql+psycopg",
        database="sql_learning",
        query={"host": "/var/run/postgresql", "port": "5433"},
    )
    engine = create_engine(database_url, poolclass=NullPool, pool_pre_ping=True)
    try:
        with engine.connect() as connection:
            transaction = connection.begin()
            try:
                identity = verify_demo_connection(connection)
                schema_exists = connection.execute(
                    text("""
                        SELECT EXISTS (
                            SELECT 1
                            FROM pg_catalog.pg_namespace
                            WHERE nspname = :schema_name
                        )
                        """),
                    {"schema_name": DEMO_SCHEMA},
                ).scalar_one()
                if schema_exists:
                    raise RuntimeError(
                        f"Šema {DEMO_SCHEMA!r} već postoji; demo je neće menjati."
                    )

                connection.exec_driver_sql(f"CREATE SCHEMA {DEMO_SCHEMA}")
                connection.exec_driver_sql(
                    f"SET LOCAL search_path TO {DEMO_SCHEMA}, pg_temp"
                )
                current_schema = connection.execute(
                    text("SELECT current_schema()")
                ).scalar_one()
                if current_schema != DEMO_SCHEMA:
                    raise RuntimeError(
                        f"Demo nije postavio očekivanu šemu: {current_schema!r}."
                    )

                create_baseline(connection)

                alembic_config = Config(str(ALEMBIC_CONFIG_PATH))
                alembic_config.attributes["connection"] = connection
                alembic_config.attributes["version_table_schema"] = DEMO_SCHEMA
                command.upgrade(alembic_config, "head")

                applied_revision = connection.execute(
                    text(f"SELECT version_num FROM {DEMO_SCHEMA}.alembic_version")
                ).scalar_one()
                if applied_revision != EXPECTED_REVISION:
                    raise RuntimeError(
                        "Alembic nije primenio očekivanu reviziju "
                        f"{EXPECTED_REVISION!r}; dobijeno {applied_revision!r}."
                    )

                command.upgrade(alembic_config, "head")
                repeated_revision = connection.execute(
                    text(f"SELECT version_num FROM {DEMO_SCHEMA}.alembic_version")
                ).scalar_one()
                if repeated_revision != EXPECTED_REVISION:
                    raise RuntimeError(
                        "Ponovljeni upgrade nije ostavio očekivanu reviziju "
                        f"{EXPECTED_REVISION!r}; dobijeno {repeated_revision!r}."
                    )

                card_rows = connection.execute(text("""
                        SELECT card_id, status, expires_on
                        FROM gift_cards_demo
                        ORDER BY card_id
                        """)).mappings().all()
                if len(card_rows) != 3 or any(
                    row["expires_on"] is None for row in card_rows
                ):
                    raise RuntimeError(
                        "Backfill expires_on nije sačuvao tri popunjena demo reda."
                    )

                constraint_validated = connection.execute(text("""
                        SELECT convalidated
                        FROM pg_catalog.pg_constraint
                        WHERE conrelid =
                            'migration_demo_12_06.gift_cards_demo'::regclass
                          AND conname = 'ck_gift_cards_demo_status'
                        """)).scalar_one()
                if constraint_validated is not True:
                    raise RuntimeError("Alembic CHECK constraint nije validiran.")

                verify_status_constraint(connection)
            finally:
                if transaction.is_active:
                    transaction.rollback()

            schema_removed = connection.execute(
                text("SELECT to_regnamespace(:schema_name) IS NULL"),
                {"schema_name": DEMO_SCHEMA},
            ).scalar_one()
            if schema_removed is not True:
                raise RuntimeError(
                    f"Rollback nije uklonio probnu šemu {DEMO_SCHEMA!r}."
                )
    finally:
        engine.dispose()

    print("Alembic demo connection:", identity)
    print("Applied and repeated revision:", repeated_revision)
    print("Backfilled gift cards:", [dict(row) for row in card_rows])
    print("Temporary schema removed by ROLLBACK:", schema_removed)


if __name__ == "__main__":
    run_migration_demo()
