from __future__ import annotations

from pathlib import Path

from sqlalchemy import Connection, create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.pool import NullPool

EXPECTED_DATABASE = "brightwater_restore_capstone_13_01"
EXPECTED_PORT = "5433"
EXPECTED_MAJOR_VERSION = 19
SQL_BLOCK_NAMES = (
    "target_guard",
    "top_15_lifetime_spend",
    "current_tier_summary",
    "proposed_tiers_4000_1500",
    "recent_spend_overall_summary",
    "sensitivity_gold_3500",
    "create_loyalty_proposal_view",
    "tier_transition_matrix",
    "validate_loyalty_proposal_view",
)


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
        or identity["server_port"] != EXPECTED_PORT
        or identity["server_major_version"] != EXPECTED_MAJOR_VERSION
        or identity["transaction_read_only"] != "off"
    ):
        raise RuntimeError(
            "Očekivana je izolovana brightwater_restore_capstone_13_01 "
            "baza, public šema, PostgreSQL 19/5433 i read-write transakcija; "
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
    sql_file = (
        repository_root
        / "fast-api-course-my-work"
        / "postgresql_for_beginners"
        / "sql"
        / "13_capstone_and_wrap_up_UPDATED"
        / "01_brightwater_loyalty_capstone.sql"
    )
    sql_blocks = read_sql_blocks(sql_file)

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

    try:
        with engine.begin() as connection:
            identity = verify_target(connection)
            connection.execute(text(sql_blocks["target_guard"]))

            top_15 = fetch_rows(
                connection,
                sql_blocks["top_15_lifetime_spend"],
            )
            current_tiers = fetch_rows(
                connection,
                sql_blocks["current_tier_summary"],
            )
            proposed_tiers = fetch_rows(
                connection,
                sql_blocks["proposed_tiers_4000_1500"],
            )
            overall_summary = fetch_one(
                connection,
                sql_blocks["recent_spend_overall_summary"],
            )
            threshold_sensitivity = fetch_rows(
                connection,
                sql_blocks["sensitivity_gold_3500"],
            )

            tier_customer_count = sum(
                require_integer(row, "customers") for row in proposed_tiers
            )
            if (
                require_integer(overall_summary, "recent_customers")
                != tier_customer_count
            ):
                raise RuntimeError(
                    "Ukupan broj kupaca ne odgovara zbiru predloženih tierova: "
                    f"overall={overall_summary}, tiers={proposed_tiers}."
                )

            connection.execute(text(sql_blocks["create_loyalty_proposal_view"]))
            transition_matrix = fetch_rows(
                connection,
                sql_blocks["tier_transition_matrix"],
            )
            validation = fetch_one(
                connection,
                sql_blocks["validate_loyalty_proposal_view"],
            )

            proposal_rows = require_integer(validation, "proposal_rows")
            classified_rows = sum(
                require_integer(validation, key)
                for key in ("gold_customers", "silver_customers", "bronze_customers")
            )
            if proposal_rows == 0 or classified_rows != proposal_rows:
                raise RuntimeError(
                    "Broj predloga i zbir tier kategorija se ne slažu: "
                    f"{validation}."
                )

            print("Capstone cilj:", identity)
            print("Top 15 po potrošnji kroz ceo period:")
            for row in top_15:
                print(row)
            print("Trenutni tierovi:")
            for row in current_tiers:
                print(row)
            print("Predlog tierova 4000/1500:")
            for row in proposed_tiers:
                print(row)
            print("Ukupni sažetak 12-mesečnog perioda:", overall_summary)
            print("Osetljivost Gold praga 3500:")
            for row in threshold_sensitivity:
                print(row)
            print("Matrica prelazaka:")
            for row in transition_matrix:
                print(row)
            print("Validacija view-a:", validation)
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
