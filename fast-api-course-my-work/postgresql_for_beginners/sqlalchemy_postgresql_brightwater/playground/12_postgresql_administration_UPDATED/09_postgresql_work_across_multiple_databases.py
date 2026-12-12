from __future__ import annotations

from typing import TypedDict

from sqlalchemy import Connection, create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import NullPool
from sqlalchemy_postgresql_brightwater.db.database import (
    SessionLocal as BrightwaterSessionLocal,
)
from sqlalchemy_postgresql_chinook.db.database import (
    SessionLocal as ChinookSessionLocal,
)

EXPECTED_PORT = "5433"
EXPECTED_MAJOR_VERSION = 19
EXPECTED_CUSTOMER_ROWS = {
    "brightwater_postgresql_practice": 500,
    "chinook_postgresql_practice": 59,
}
EXPECTED_COMBINED_ROWS = sum(EXPECTED_CUSTOMER_ROWS.values())


class CustomerSummary(TypedDict):
    database_name: str
    customer_rows: int


def read_customer_summary(
    session_factory: sessionmaker[Session],
    expected_database: str,
) -> CustomerSummary:
    expected_rows = EXPECTED_CUSTOMER_ROWS[expected_database]

    with session_factory() as session:
        with session.begin():
            session.execute(
                text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
            )
            identity = dict(session.execute(text("""
                        SELECT
                            current_database() AS database_name,
                            current_setting('port') AS server_port,
                            current_setting('server_version_num')::integer / 10000
                                AS server_major_version,
                            current_setting('transaction_read_only')
                                AS transaction_read_only,
                            current_setting('transaction_isolation')
                                AS transaction_isolation
                        """)).mappings().one())
            if (
                identity["database_name"] != expected_database
                or identity["server_port"] != EXPECTED_PORT
                or identity["server_major_version"] != EXPECTED_MAJOR_VERSION
                or identity["transaction_read_only"] != "on"
                or identity["transaction_isolation"] != "repeatable read"
            ):
                raise RuntimeError("Neočekivana read-only konekcija: " f"{identity}")

            customer_rows = int(
                session.execute(
                    text("SELECT count(*) FROM public.customers")
                ).scalar_one()
            )

    if customer_rows != expected_rows:
        raise RuntimeError(
            f"{expected_database} je očekivao {expected_rows} redova kupaca, "
            f"a vratio {customer_rows}."
        )

    summary: CustomerSummary = {
        "database_name": expected_database,
        "customer_rows": customer_rows,
    }
    print("Read-only source:", identity, "customer_rows:", customer_rows)
    return summary


def verify_sql_learning_connection(
    connection: Connection,
) -> dict[str, object]:
    identity: dict[str, object] = dict(connection.execute(text("""
            SELECT
                current_database() AS database_name,
                current_setting('port') AS server_port,
                current_setting('server_version_num')::integer / 10000
                    AS server_major_version,
                current_setting('transaction_read_only') AS transaction_read_only
            """)).mappings().one())
    if (
        identity["database_name"] != "sql_learning"
        or identity["server_port"] != EXPECTED_PORT
        or identity["server_major_version"] != EXPECTED_MAJOR_VERSION
        or identity["transaction_read_only"] != "off"
    ):
        raise RuntimeError(
            "TEMP staging zahteva sql_learning PostgreSQL 19/5433 "
            f"u read-write transakciji; dobijeno {identity}"
        )
    return identity


def stage_and_verify_summaries(summaries: list[CustomerSummary]) -> None:
    database_url = URL.create(
        "postgresql+psycopg",
        database="sql_learning",
        query={"host": "/var/run/postgresql", "port": EXPECTED_PORT},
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
                    CREATE TEMP TABLE lesson_12_09_customer_summary (
                        database_name text PRIMARY KEY,
                        customer_rows bigint NOT NULL CHECK (customer_rows >= 0)
                    ) ON COMMIT DROP
                    """)
                connection.execute(
                    text("""
                        INSERT INTO lesson_12_09_customer_summary (
                            database_name, customer_rows
                        )
                        VALUES (:database_name, :customer_rows)
                        """),
                    summaries,
                )

                staged_rows = connection.execute(text("""
                        SELECT database_name, customer_rows
                        FROM lesson_12_09_customer_summary
                        ORDER BY database_name
                        """)).mappings().all()
                metrics = dict(connection.execute(text("""
                        SELECT
                            count(*) AS source_databases,
                            sum(customer_rows) AS combined_customer_rows
                        FROM lesson_12_09_customer_summary
                        """)).mappings().one())
                if (
                    len(staged_rows) != 2
                    or int(metrics["source_databases"]) != 2
                    or int(metrics["combined_customer_rows"]) != EXPECTED_COMBINED_ROWS
                ):
                    raise RuntimeError(
                        "Neočekivan rezultat TEMP staging-a: "
                        f"rows={staged_rows}, metrics={metrics}"
                    )

                print("sql_learning scratch connection:", identity)
                print("Staged source summaries:", [dict(row) for row in staged_rows])
                print(
                    "Combined customer rows (not a unique-person count):",
                    metrics["combined_customer_rows"],
                )

                transaction.rollback()
                temp_table_removed = bool(connection.execute(text("""
                        SELECT to_regclass(
                            'pg_temp.lesson_12_09_customer_summary'
                        ) IS NULL
                        """)).scalar_one())
                if not temp_table_removed:
                    raise RuntimeError(
                        "ROLLBACK nije uklonio privremenu staging tabelu."
                    )
                print("TEMP staging removed by ROLLBACK:", temp_table_removed)
            finally:
                if transaction.is_active:
                    transaction.rollback()
                if connection.in_transaction():
                    connection.rollback()
    finally:
        engine.dispose()


def main() -> None:
    summaries = [
        read_customer_summary(
            BrightwaterSessionLocal,
            "brightwater_postgresql_practice",
        ),
        read_customer_summary(
            ChinookSessionLocal,
            "chinook_postgresql_practice",
        ),
    ]
    combined_rows = sum(summary["customer_rows"] for summary in summaries)
    if combined_rows != EXPECTED_COMBINED_ROWS:
        raise RuntimeError(
            f"Očekivano je {EXPECTED_COMBINED_ROWS} redova, dobijeno {combined_rows}."
        )
    print(
        "Application-level total (not a unique-person count):",
        combined_rows,
    )
    stage_and_verify_summaries(summaries)


if __name__ == "__main__":
    main()
