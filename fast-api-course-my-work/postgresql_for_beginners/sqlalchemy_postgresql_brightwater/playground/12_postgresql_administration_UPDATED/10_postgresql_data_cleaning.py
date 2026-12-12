from __future__ import annotations

import csv
from pathlib import Path
from typing import TypedDict

from sqlalchemy import Connection, create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.pool import NullPool
from sqlalchemy_postgresql_brightwater.db.database import (
    SessionLocal as BrightwaterSessionLocal,
)

EXPECTED_PORT = "5433"
EXPECTED_MAJOR_VERSION = 19
SQL_BLOCK_NAMES = (
    "profile_raw_signups",
    "preview_raw_signups",
    "create_cleaned_signups",
    "show_duplicate_groups",
    "show_email_review",
    "show_phone_review",
    "show_state_review",
    "create_load_preview",
    "show_load_status_counts",
    "show_ready_rows",
    "verify_result_counts",
)
CSV_COLUMNS = (
    "first_name",
    "last_name",
    "email",
    "phone",
    "state",
    "signed_up_on",
)


class SignupRow(TypedDict):
    first_name: str
    last_name: str
    email: str
    phone: str
    state: str
    signed_up_on: str


def read_signups(source_csv: Path) -> list[SignupRow]:
    if not source_csv.is_file():
        raise FileNotFoundError(f"Nedostaje ulazni CSV fajl: {source_csv}")

    signups: list[SignupRow] = []
    with source_csv.open("r", encoding="utf-8-sig", newline="") as input_file:
        reader = csv.reader(input_file)
        header = next(reader, None)
        if header != list(CSV_COLUMNS):
            raise ValueError(
                f"Neočekivano CSV zaglavlje: očekivano {CSV_COLUMNS}, "
                f"dobijeno {header}."
            )

        for line_number, values in enumerate(reader, start=2):
            if len(values) != len(CSV_COLUMNS):
                raise ValueError(
                    f"CSV red {line_number}: očekivano je {len(CSV_COLUMNS)} "
                    f"polja, a dobijeno {len(values)}."
                )
            signups.append(
                {
                    "first_name": values[0],
                    "last_name": values[1],
                    "email": values[2],
                    "phone": values[3],
                    "state": values[4],
                    "signed_up_on": values[5],
                }
            )

    if not signups:
        raise ValueError(f"CSV fajl nema redove podataka: {source_csv}")
    return signups


def read_sql_blocks(sql_file: Path) -> dict[str, str]:
    if not sql_file.is_file():
        raise FileNotFoundError(f"Nedostaje SQL fajl: {sql_file}")

    blocks: dict[str, str] = {}
    current_name: str | None = None
    current_lines: list[str] = []

    def save_current_block() -> None:
        if current_name is None:
            return
        statement = "\n".join(current_lines).strip()
        if not statement:
            raise ValueError(f"SQL blok {current_name!r} je prazan: {sql_file}")
        if current_name in blocks:
            raise ValueError(f"SQL blok {current_name!r} je dupliran: {sql_file}")
        blocks[current_name] = statement

    for line in sql_file.read_text(encoding="utf-8").splitlines():
        if line.startswith("-- @block "):
            save_current_block()
            current_name = line.removeprefix("-- @block ").strip()
            if not current_name:
                raise ValueError(f"SQL fajl sadrži prazan @block marker: {sql_file}")
            current_lines = []
        elif current_name is not None:
            current_lines.append(line)
    save_current_block()

    if tuple(blocks) != SQL_BLOCK_NAMES:
        missing = sorted(set(SQL_BLOCK_NAMES) - blocks.keys())
        unexpected = sorted(blocks.keys() - set(SQL_BLOCK_NAMES))
        raise ValueError(
            "SQL blokovi ne odgovaraju očekivanom redosledu/skupu: "
            f"missing={missing}, unexpected={unexpected}, "
            f"found={tuple(blocks)}."
        )
    return blocks


def read_brightwater_email_snapshot() -> list[str]:
    with BrightwaterSessionLocal() as session:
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
                identity["database_name"] != "brightwater_postgresql_practice"
                or identity["server_port"] != EXPECTED_PORT
                or identity["server_major_version"] != EXPECTED_MAJOR_VERSION
                or identity["transaction_read_only"] != "on"
                or identity["transaction_isolation"] != "repeatable read"
            ):
                raise RuntimeError(
                    "Očekivana je read-only REPEATABLE READ Brightwater "
                    f"konekcija na PostgreSQL 19/5433; dobijeno {identity}."
                )

            email_values = session.execute(text("""
                    SELECT DISTINCT lower(btrim(email)) AS email
                    FROM public.customers
                    WHERE NULLIF(btrim(email), '') IS NOT NULL
                    ORDER BY email
                    """)).scalars().all()

    emails = [str(email) for email in email_values]
    if not emails:
        raise RuntimeError("Brightwater snapshot nije sadržao nijednu email adresu.")
    print(
        "Brightwater read-only email snapshot:",
        len(emails),
        "distinct normalized addresses",
    )
    return emails


def verify_sql_learning_connection(connection: Connection) -> dict[str, object]:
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
            f"u read-write transakciji; dobijeno {identity}."
        )
    return identity


def fetch_rows(connection: Connection, statement: str) -> list[dict[str, object]]:
    return [dict(row) for row in connection.execute(text(statement)).mappings().all()]


def fetch_one(connection: Connection, statement: str) -> dict[str, object]:
    return dict(connection.execute(text(statement)).mappings().one())


def require_integer(row: dict[str, object], key: str) -> int:
    value = row[key]
    if not isinstance(value, int):
        raise TypeError(f"Polje {key!r} mora biti ceo broj, dobijeno: {value!r}.")
    return value


def stage_and_clean(
    signups: list[SignupRow],
    brightwater_emails: list[str],
    sql_blocks: dict[str, str],
) -> None:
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
                    CREATE TEMP TABLE lesson_12_10_brightwater_customer_emails (
                        email text PRIMARY KEY
                    ) ON COMMIT DROP
                    """)
                connection.exec_driver_sql("""
                    CREATE TEMP TABLE lesson_12_10_raw_signups (
                        source_row_number bigint GENERATED ALWAYS AS IDENTITY
                            PRIMARY KEY,
                        first_name text,
                        last_name text,
                        email text,
                        phone text,
                        state text,
                        signed_up_on text
                    ) ON COMMIT DROP
                    """)

                connection.execute(
                    text("""
                        INSERT INTO lesson_12_10_brightwater_customer_emails (email)
                        VALUES (:email)
                        ON CONFLICT (email) DO NOTHING
                        """),
                    [{"email": email} for email in brightwater_emails],
                )
                connection.execute(
                    text("""
                        INSERT INTO lesson_12_10_raw_signups (
                            first_name,
                            last_name,
                            email,
                            phone,
                            state,
                            signed_up_on
                        )
                        VALUES (
                            :first_name,
                            :last_name,
                            :email,
                            :phone,
                            :state,
                            :signed_up_on
                        )
                        """),
                    signups,
                )

                profile = fetch_one(
                    connection,
                    sql_blocks["profile_raw_signups"],
                )
                if require_integer(profile, "raw_rows") != len(signups):
                    raise RuntimeError(
                        "CSV redovi se nisu u potpunosti preneli u TEMP staging: "
                        f"CSV={len(signups)}, staging={profile['raw_rows']}."
                    )

                raw_sample = fetch_rows(
                    connection,
                    sql_blocks["preview_raw_signups"],
                )
                connection.execute(text(sql_blocks["create_cleaned_signups"]))
                duplicate_groups = fetch_rows(
                    connection,
                    sql_blocks["show_duplicate_groups"],
                )
                email_reviews = fetch_rows(
                    connection,
                    sql_blocks["show_email_review"],
                )
                phone_reviews = fetch_rows(
                    connection,
                    sql_blocks["show_phone_review"],
                )
                state_reviews = fetch_rows(
                    connection,
                    sql_blocks["show_state_review"],
                )
                connection.execute(text(sql_blocks["create_load_preview"]))
                status_counts = fetch_rows(
                    connection,
                    sql_blocks["show_load_status_counts"],
                )
                ready_rows = fetch_rows(
                    connection,
                    sql_blocks["show_ready_rows"],
                )
                metrics = fetch_one(
                    connection,
                    sql_blocks["verify_result_counts"],
                )
                if (
                    require_integer(metrics, "raw_rows") != len(signups)
                    or require_integer(metrics, "ready_rows") != len(ready_rows)
                    or require_integer(metrics, "load_preview_rows") != len(ready_rows)
                ):
                    raise RuntimeError(
                        "Staging i load preview brojevi se ne slažu: "
                        f"metrics={metrics}, ready_rows={len(ready_rows)}."
                    )

                print("sql_learning scratch connection:", identity)
                print("Raw profile:", profile)
                print("Raw sample rows:", len(raw_sample))
                print("Duplicate email groups:", duplicate_groups)
                print("Email review rows:", email_reviews)
                print("Phone review rows:", phone_reviews)
                print("State review rows:", state_reviews)
                print("Load status counts:", status_counts)
                print("READY preview rows:", len(ready_rows))
                print("Pipeline counts:", metrics)

                transaction.rollback()
                temp_tables_removed = bool(connection.execute(text("""
                        SELECT
                            to_regclass(
                                'pg_temp.lesson_12_10_brightwater_customer_emails'
                            ) IS NULL
                            AND to_regclass(
                                'pg_temp.lesson_12_10_raw_signups'
                            ) IS NULL
                            AND to_regclass(
                                'pg_temp.lesson_12_10_cleaned_signups'
                            ) IS NULL
                            AND to_regclass(
                                'pg_temp.lesson_12_10_load_preview'
                            ) IS NULL
                        """)).scalar_one())
                if not temp_tables_removed:
                    raise RuntimeError(
                        "ROLLBACK nije uklonio sve lesson 12/10 TEMP tabele."
                    )
                print("All lesson 12/10 TEMP tables removed by ROLLBACK:", True)
            finally:
                if transaction.is_active:
                    transaction.rollback()
                if connection.in_transaction():
                    connection.rollback()
    finally:
        engine.dispose()


def main() -> None:
    repository_root = Path(__file__).resolve().parents[5]
    source_csv = (
        repository_root
        / "fast-api-course-my-work"
        / "sqlite_for_beginners"
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "new_signups.csv"
    )
    sql_file = (
        repository_root
        / "fast-api-course-my-work"
        / "postgresql_for_beginners"
        / "sql"
        / "12_postgresql_administration_UPDATED"
        / "10_postgresql_data_cleaning.sql"
    )

    signups = read_signups(source_csv)
    sql_blocks = read_sql_blocks(sql_file)
    brightwater_emails = read_brightwater_email_snapshot()
    stage_and_clean(signups, brightwater_emails, sql_blocks)


if __name__ == "__main__":
    main()
