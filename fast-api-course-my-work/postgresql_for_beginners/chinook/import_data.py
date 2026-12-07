from __future__ import annotations

import re
import sqlite3
from datetime import datetime
from decimal import Decimal
from pathlib import Path
from typing import TypeVar

import psycopg
from psycopg import sql

ROOT = Path(__file__).resolve().parents[3]
SOURCE_DATABASE = (
    ROOT
    / "fast-api-course-my-work/sqlite_for_beginners/playground/databases/chinook_practice.db"
)
TARGET_DATABASE = "chinook_postgresql_practice"
TARGET_DSN = (
    "host=/var/run/postgresql port=5433 dbname=chinook_postgresql_practice"
)

IMPORT_ORDER = (
    "artists",
    "employees",
    "genres",
    "media_types",
    "playlists",
    "albums",
    "customers",
    "tracks",
    "invoices",
    "invoice_items",
    "playlist_track",
)

IDENTITY_COLUMNS = {
    "artists": "artist_id",
    "albums": "album_id",
    "customers": "customer_id",
    "employees": "employee_id",
    "genres": "genre_id",
    "invoice_items": "invoice_line_id",
    "invoices": "invoice_id",
    "media_types": "media_type_id",
    "playlists": "playlist_id",
    "tracks": "track_id",
}

_RowT = TypeVar("_RowT")


def _require_row(row: _RowT | None, purpose: str) -> _RowT:
    if row is None:
        raise RuntimeError(f"PostgreSQL returned no row while {purpose}.")
    return row


def to_snake_case(identifier: str) -> str:
    return re.sub(r"(?<!^)(?=[A-Z])", "_", identifier).lower()


def quote_sqlite_identifier(identifier: str) -> str:
    return '"' + identifier.replace('"', '""') + '"'


def convert_value(value: object, declared_type: str) -> object:
    if value is None:
        return None

    normalized_type = declared_type.upper()
    if "DATETIME" in normalized_type:
        return datetime.fromisoformat(str(value))
    if "NUMERIC" in normalized_type or "DECIMAL" in normalized_type:
        return Decimal(str(value))
    return value


def table_rows(
    source: sqlite3.Connection, table_name: str
) -> tuple[list[str], list[tuple[object, ...]]]:
    quoted_table = quote_sqlite_identifier(table_name)
    column_info = source.execute(f"PRAGMA table_info({quoted_table})").fetchall()
    source_columns = [str(column["name"]) for column in column_info]
    target_columns = [to_snake_case(name) for name in source_columns]
    declared_types = {
        str(column["name"]): str(column["type"]) for column in column_info
    }

    primary_key_columns = sorted(
        (
            int(column["pk"]),
            str(column["name"]),
        )
        for column in column_info
        if int(column["pk"]) > 0
    )
    order_by = ""
    if primary_key_columns:
        primary_key_sql = ", ".join(
            quote_sqlite_identifier(name) for _, name in primary_key_columns
        )
        order_by = f" ORDER BY {primary_key_sql}"

    rows = source.execute(f"SELECT * FROM {quoted_table}{order_by}").fetchall()
    values = [
        tuple(
            convert_value(row[name], declared_types[name])
            for name in source_columns
        )
        for row in rows
    ]
    return target_columns, values


def main() -> None:
    if not SOURCE_DATABASE.is_file():
        raise FileNotFoundError(f"SQLite practice database not found: {SOURCE_DATABASE}")

    source_uri = f"{SOURCE_DATABASE.as_uri()}?mode=ro"
    with sqlite3.connect(source_uri, uri=True) as source:
        source.row_factory = sqlite3.Row
        source_tables = {
            str(row["name"])
            for row in source.execute(
                "SELECT name FROM sqlite_schema "
                "WHERE type = 'table' AND name NOT LIKE 'sqlite_%'"
            )
        }
        if source_tables != set(IMPORT_ORDER):
            raise RuntimeError(
                "Unexpected SQLite Chinook tables. "
                f"Expected {sorted(IMPORT_ORDER)}, found {sorted(source_tables)}."
            )

        with psycopg.connect(TARGET_DSN) as target:
            current_database = _require_row(
                target.execute("SELECT current_database()").fetchone(),
                "checking the current database",
            )[0]
            if current_database != TARGET_DATABASE:
                raise RuntimeError(
                    f"Refusing to import into unexpected database: {current_database}"
                )

            target_tables = {
                row[0]
                for row in target.execute(
                    "SELECT tablename FROM pg_tables WHERE schemaname = 'public'"
                )
            }
            if target_tables != set(IMPORT_ORDER):
                raise RuntimeError(
                    "Target schema does not contain exactly the expected Chinook "
                    "tables. Apply chinook/schema.sql to an empty database first. "
                    f"Found: {sorted(target_tables)}."
                )

            existing_counts = {
                table: _require_row(
                    target.execute(
                        sql.SQL("SELECT COUNT(*) FROM {}").format(sql.Identifier(table))
                    ).fetchone(),
                    f"counting rows in {table}",
                )[0]
                for table in IMPORT_ORDER
            }
            non_empty_tables = {
                table: count for table, count in existing_counts.items() if count
            }
            if non_empty_tables:
                raise RuntimeError(
                    "Target tables already contain data; refusing to duplicate or "
                    f"overwrite it. Counts: {non_empty_tables}."
                )

            imported_counts: dict[str, int] = {}
            for table in IMPORT_ORDER:
                target_columns, rows = table_rows(source, table)
                statement = sql.SQL("INSERT INTO {} ({}) VALUES ({})").format(
                    sql.Identifier(table),
                    sql.SQL(", ").join(
                        sql.Identifier(column) for column in target_columns
                    ),
                    sql.SQL(", ").join(sql.Placeholder() for _ in target_columns),
                )
                with target.cursor() as cursor:
                    cursor.executemany(statement, rows)
                imported_counts[table] = len(rows)

            for table, identity_column in IDENTITY_COLUMNS.items():
                maximum_id = _require_row(
                    target.execute(
                        sql.SQL("SELECT MAX({}) FROM {}").format(
                            sql.Identifier(identity_column),
                            sql.Identifier(table),
                        )
                    ).fetchone(),
                    f"reading the maximum ID from {table}",
                )[0]
                sequence_name = _require_row(
                    target.execute(
                        "SELECT pg_get_serial_sequence(%s, %s)",
                        (f"public.{table}", identity_column),
                    ).fetchone(),
                    f"looking up the identity sequence for {table}.{identity_column}",
                )[0]
                if sequence_name is None:
                    raise RuntimeError(
                        f"No identity sequence found for {table}.{identity_column}"
                    )
                target.execute(
                    "SELECT setval(%s::regclass, %s, %s)",
                    (
                        sequence_name,
                        maximum_id if maximum_id is not None else 1,
                        maximum_id is not None,
                    ),
                )

            stored_counts = {
                table: _require_row(
                    target.execute(
                        sql.SQL("SELECT COUNT(*) FROM {}").format(sql.Identifier(table))
                    ).fetchone(),
                    f"verifying the row count for {table}",
                )[0]
                for table in IMPORT_ORDER
            }
            if stored_counts != imported_counts:
                raise RuntimeError(
                    "PostgreSQL row counts do not match the imported source counts: "
                    f"{stored_counts} != {imported_counts}"
                )

    for table in IMPORT_ORDER:
        print(f"{table}: {imported_counts[table]} rows")
    print(f"Imported Chinook data into PostgreSQL database {TARGET_DATABASE}.")


if __name__ == "__main__":
    main()
