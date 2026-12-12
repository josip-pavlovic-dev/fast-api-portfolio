from __future__ import annotations

from pathlib import Path

from sqlalchemy import Connection, create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.pool import NullPool

EXPECTED_DATABASE = "brightwater_restore_handover_13_02"
EXPECTED_PORT = "5433"
EXPECTED_MAJOR_VERSION = 19
PREFLIGHT_BLOCK_NAMES = (
    "target_guard",
    "baseline_counts",
    "baseline_guard",
    "fk_health_checks",
    "unvalidated_constraints",
    "loyalty_query_plan_before",
    "wal_settings",
)
MIGRATION_BLOCK_NAMES = (
    "migration_history_table",
    "migration_guard",
    "create_loyalty_index",
    "analyze_orders",
    "refresh_loyalty_view",
    "add_new_tier_column",
    "backfill_new_tier",
    "migration_postcondition",
    "record_migration",
)
VERIFICATION_BLOCK_NAMES = (
    "target_guard",
    "post_migration_row_counts",
    "migration_history",
    "tier_counts",
    "proposal_summary",
    "expected_result_guard",
    "fk_health_checks",
    "customers_new_tier_constraint",
    "loyalty_index_definition",
    "loyalty_query_plan_after",
    "wal_settings",
)


def read_sql_blocks(sql_file: Path, expected_names: tuple[str, ...]) -> dict[str, str]:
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

    if tuple(blocks) != expected_names:
        missing = sorted(set(expected_names) - blocks.keys())
        unexpected = sorted(blocks.keys() - set(expected_names))
        raise ValueError(
            "SQL blokovi ne odgovaraju očekivanom redosledu/skupu: "
            f"missing={missing}, unexpected={unexpected}, found={tuple(blocks)}."
        )
    return blocks


def verify_target(connection: Connection) -> dict[str, object]:
    identity = dict(connection.execute(text("""
        SELECT
            current_database() AS database_name,
            current_schema() AS schema_name,
            current_setting('port') AS server_port,
            current_setting('server_version_num')::integer / 10000
                AS server_major_version,
            current_setting('transaction_read_only') AS transaction_read_only
        """)).mappings().one())
    if (
        identity["database_name"] != EXPECTED_DATABASE
        or identity["schema_name"] != "public"
        or identity["server_port"] != EXPECTED_PORT
        or identity["server_major_version"] != EXPECTED_MAJOR_VERSION
        or identity["transaction_read_only"] != "off"
    ):
        raise RuntimeError(
            "Očekuje se brightwater_restore_handover_13_02/public, "
            "PostgreSQL 19/5433 i read-write transakcija; "
            f"dobijeno {identity}."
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


def main() -> None:
    repository_root = Path(__file__).resolve().parents[5]
    sql_directory = (
        repository_root
        / "fast-api-course-my-work"
        / "postgresql_for_beginners"
        / "sql"
        / "13_capstone_and_wrap_up_UPDATED"
    )
    preflight_blocks = read_sql_blocks(
        sql_directory / "02_postgresql_healthy_database_handover.sql",
        PREFLIGHT_BLOCK_NAMES,
    )
    migration_blocks = read_sql_blocks(
        sql_directory / "migrations" / "1302_0001_add_customer_new_tier.sql",
        MIGRATION_BLOCK_NAMES,
    )
    verification_blocks = read_sql_blocks(
        sql_directory / "03_postgresql_handover_verification.sql",
        VERIFICATION_BLOCK_NAMES,
    )

    database_url = URL.create(
        "postgresql+psycopg",
        database=EXPECTED_DATABASE,
        query={"host": "/var/run/postgresql", "port": EXPECTED_PORT},
    )
    engine = create_engine(
        database_url,
        poolclass=NullPool,
        pool_pre_ping=True,
    )
    report: dict[str, object] = {}

    try:
        with engine.begin() as connection:
            connection.exec_driver_sql("SET LOCAL search_path TO public, pg_temp")
            report["identity"] = verify_target(connection)

            for block_name in PREFLIGHT_BLOCK_NAMES:
                statement = preflight_blocks[block_name]
                if block_name in {
                    "baseline_counts",
                    "fk_health_checks",
                    "unvalidated_constraints",
                    "loyalty_query_plan_before",
                    "wal_settings",
                }:
                    report_key = {
                        "baseline_counts": "baseline_counts_before",
                        "fk_health_checks": "fk_health_checks_before",
                        "unvalidated_constraints": "unvalidated_constraints_before",
                        "loyalty_query_plan_before": "loyalty_query_plan_before",
                        "wal_settings": "wal_settings_before",
                    }[block_name]
                    report[report_key] = fetch_rows(connection, statement)
                else:
                    connection.execute(text(statement))

            baseline = report["baseline_counts_before"]
            if not isinstance(baseline, list) or len(baseline) != 1:
                raise RuntimeError(f"Neočekivan početni izveštaj: {baseline}")
            baseline_row = baseline[0]
            expected_counts = {
                "customers": 500,
                "orders": 3413,
                "order_items": 6826,
            }
            for key, expected_value in expected_counts.items():
                if require_integer(baseline_row, key) != expected_value:
                    raise RuntimeError(
                        f"Neočekivan početni broj za {key}: {baseline_row}."
                    )
            if baseline_row["latest_order_date"].isoformat() != "2026-10-31":
                raise RuntimeError(
                    f"Neočekivan poslednji datum porudžbine: {baseline_row}."
                )

            fk_checks = report["fk_health_checks_before"]
            if not isinstance(fk_checks, list) or any(
                require_integer(row, "violation_count") != 0 for row in fk_checks
            ):
                raise RuntimeError(f"Health provera je našla FK siročad: {fk_checks}")

            unvalidated = report["unvalidated_constraints_before"]
            if unvalidated:
                raise RuntimeError(
                    f"Pronađeni su nevalidirani constraint-i: {unvalidated}"
                )

            for block_name in MIGRATION_BLOCK_NAMES:
                connection.execute(text(migration_blocks[block_name]))

            for block_name in VERIFICATION_BLOCK_NAMES:
                statement = verification_blocks[block_name]
                if block_name in {
                    "post_migration_row_counts",
                    "migration_history",
                    "tier_counts",
                    "proposal_summary",
                    "fk_health_checks",
                    "customers_new_tier_constraint",
                    "loyalty_index_definition",
                    "loyalty_query_plan_after",
                    "wal_settings",
                }:
                    report_key = (
                        "fk_health_checks_after"
                        if block_name == "fk_health_checks"
                        else (
                            f"{block_name}_after"
                            if block_name == "wal_settings"
                            else block_name
                        )
                    )
                    report[report_key] = fetch_rows(connection, statement)
                else:
                    connection.execute(text(statement))

            post_counts = report["post_migration_row_counts"]
            if not isinstance(post_counts, list) or len(post_counts) != 1:
                raise RuntimeError(f"Neočekivani post-migration brojevi: {post_counts}")
            for key, expected_value in expected_counts.items():
                if require_integer(post_counts[0], key) != expected_value:
                    raise RuntimeError(
                        f"Migracija je promenila neočekivan broj za {key}: {post_counts}."
                    )

            expected_tiers = {
                "(NULL)": 27,
                "Bronze": 359,
                "Silver": 103,
                "Gold": 11,
            }
            tier_rows = report["tier_counts"]
            if not isinstance(tier_rows, list):
                raise RuntimeError(f"Neočekivana tier provera: {tier_rows}")
            actual_tiers = {
                str(row["new_tier"]): require_integer(row, "customers")
                for row in tier_rows
            }
            if actual_tiers != expected_tiers:
                raise RuntimeError(
                    f"Tier brojevi ne odgovaraju snapshot-u: {actual_tiers}."
                )

            history = report["migration_history"]
            if (
                not isinstance(history, list)
                or len(history) != 1
                or history[0]["version"] != "13_02_001"
            ):
                raise RuntimeError(f"Neočekivana evidencija migracije: {history}")

            proposal_summary = report["proposal_summary"]
            if (
                not isinstance(proposal_summary, list)
                or len(proposal_summary) != 1
                or require_integer(proposal_summary[0], "proposal_rows") != 473
            ):
                raise RuntimeError(
                    f"Broj loyalty predloga nije očekivan: {proposal_summary}"
                )

            post_fk_checks = report["fk_health_checks_after"]
            if not isinstance(post_fk_checks, list) or any(
                require_integer(row, "violation_count") != 0 for row in post_fk_checks
            ):
                raise RuntimeError(
                    f"Post-migration health provera nije prošla: {post_fk_checks}"
                )

            constraint_rows = report["customers_new_tier_constraint"]
            if (
                not isinstance(constraint_rows, list)
                or len(constraint_rows) != 1
                or constraint_rows[0]["convalidated"] is not True
            ):
                raise RuntimeError(
                    f"CHECK constraint nije validiran: {constraint_rows}"
                )

            index_rows = report["loyalty_index_definition"]
            if (
                not isinstance(index_rows, list)
                or len(index_rows) != 1
                or "USING btree (order_date, customer_id)"
                not in str(index_rows[0]["index_definition"])
            ):
                raise RuntimeError(
                    f"Neočekivana definicija loyalty indeksa: {index_rows}"
                )

        print("Capstone cilj:", report["identity"])
        print("Početno stanje:", report["baseline_counts_before"])
        print("FK provere pre migracije:", report["fk_health_checks_before"])
        print("Plan loyalty upita pre indeksa:", report["loyalty_query_plan_before"])
        print("WAL postavke pre migracije:", report["wal_settings_before"])
        print("Brojevi redova posle migracije:", report["post_migration_row_counts"])
        print("Evidencija migracije:", report["migration_history"])
        print("Brojevi po tieru:", report["tier_counts"])
        print("Sažetak loyalty view-a:", report["proposal_summary"])
        print("FK provere posle migracije:", report["fk_health_checks_after"])
        print("CHECK constraint:", report["customers_new_tier_constraint"])
        print("Loyalty indeks:", report["loyalty_index_definition"])
        print("Plan loyalty upita posle indeksa:", report["loyalty_query_plan_after"])
        print("WAL postavke posle migracije:", report["wal_settings_after"])
        print("SQLAlchemy transakcija je uspešno potvrđena.")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
