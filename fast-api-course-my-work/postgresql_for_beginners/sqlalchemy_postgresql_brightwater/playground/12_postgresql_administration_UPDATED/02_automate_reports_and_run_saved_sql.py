from __future__ import annotations

import csv
import tempfile
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from sqlalchemy import text
from sqlalchemy.orm import Session
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal

REPORTS = (
    (
        "weekly_revenue.csv",
        "02_weekly_revenue.sql",
        (
            "period_start_date",
            "period_end_date",
            "orders_included",
            "sales_after_discounts",
        ),
    ),
    (
        "weekly_orders_by_channel.csv",
        "02_weekly_orders_by_channel.sql",
        (
            "period_start_date",
            "period_end_date",
            "channel",
            "order_count",
        ),
    ),
    (
        "weekly_top_products.csv",
        "02_weekly_top_products.sql",
        (
            "period_start_date",
            "period_end_date",
            "product_id",
            "product_name",
            "units",
        ),
    ),
    (
        "discontinued_products.csv",
        "02_discontinued_products.sql",
        (
            "product_id",
            "sku",
            "product_name",
            "category_id",
            "unit_price",
        ),
    ),
)


def verify_connection(session: Session) -> str:
    identity = session.execute(text("""
            SELECT
                current_database() AS database_name,
                current_setting('port') AS server_port,
                current_setting('transaction_read_only') AS transaction_read_only,
                current_setting('transaction_isolation') AS transaction_isolation
            """)).mappings().one()
    if (
        identity["database_name"] != "brightwater_postgresql_practice"
        or identity["server_port"] != "5433"
        or identity["transaction_read_only"] != "on"
        or identity["transaction_isolation"] != "repeatable read"
    ):
        raise RuntimeError(
            "Neočekivana konekcija ili režim transakcije: " f"{dict(identity)}"
        )

    latest_order_date = session.execute(
        text("SELECT MAX(order_date) FROM orders")
    ).scalar_one_or_none()
    if latest_order_date is None:
        raise RuntimeError(
            "Brightwater orders tabela nema porudžbine; izveštaj nije napravljen."
        )
    return str(latest_order_date)


def load_reports(
    session: Session,
    sql_directory: Path,
) -> dict[str, tuple[list[str], list[dict[str, Any]]]]:
    reports: dict[str, tuple[list[str], list[dict[str, Any]]]] = {}
    for output_name, query_name, expected_columns in REPORTS:
        query_path = sql_directory / query_name
        if not query_path.is_file():
            raise FileNotFoundError(f"Nedostaje sačuvani SQL upit: {query_path}")

        statement = text(query_path.read_text(encoding="utf-8"))
        result = session.execute(statement)
        columns = list(result.keys())
        if columns != list(expected_columns):
            raise RuntimeError(
                f"Neočekivane kolone u {query_path.name}: {columns}; "
                f"očekivano {expected_columns}."
            )
        rows = [dict(row) for row in result.mappings().all()]
        reports[output_name] = (columns, rows)

    revenue_rows = reports["weekly_revenue.csv"][1]
    if len(revenue_rows) != 1:
        raise RuntimeError(
            "Izveštaj o prodaji mora vratiti tačno jedan zbirni red; "
            f"dobijeno je {len(revenue_rows)}."
        )
    return reports


def write_reports(
    reports: dict[str, tuple[list[str], list[dict[str, Any]]]],
    output_parent: Path,
) -> Path:
    output_parent.mkdir(parents=True, exist_ok=True)
    run_id = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    output_directory = Path(tempfile.mkdtemp(prefix=f"{run_id}.", dir=output_parent))

    for output_name, (columns, rows) in reports.items():
        output_path = output_directory / output_name
        with output_path.open("x", encoding="utf-8", newline="") as output_file:
            writer = csv.DictWriter(
                output_file,
                fieldnames=columns,
                extrasaction="raise",
                lineterminator="\n",
            )
            writer.writeheader()
            writer.writerows(rows)

    (output_directory / "COMPLETE").write_text(
        "All four reports were generated successfully.\n",
        encoding="utf-8",
    )
    return output_directory


def main() -> None:
    repository_root = Path(__file__).resolve().parents[5]
    sql_directory = (
        repository_root
        / "fast-api-course-my-work"
        / "postgresql_for_beginners"
        / "sql"
        / "12_postgresql_administration_UPDATED"
    )
    output_parent = (
        repository_root
        / "fast-api-course-my-work"
        / "postgresql_for_beginners"
        / "playground"
        / "exports"
        / "12_02_sqlalchemy"
    )

    with SessionLocal() as session:
        session.execute(
            text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        )
        latest_order_date = verify_connection(session)
        reports = load_reports(session, sql_directory)

    output_directory = write_reports(reports, output_parent)
    for filename, (_, rows) in reports.items():
        print(f"{filename}: {len(rows)} redova")
    print(f"Sidreni datum porudžbine: {latest_order_date}")
    print(f"COMPLETE: {output_directory / 'COMPLETE'}")


if __name__ == "__main__":
    main()
