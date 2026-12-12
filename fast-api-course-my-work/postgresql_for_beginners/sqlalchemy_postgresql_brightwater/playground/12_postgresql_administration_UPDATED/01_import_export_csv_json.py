from __future__ import annotations

import csv
import json
from decimal import Decimal, InvalidOperation
from pathlib import Path
from typing import Any, TypedDict

from sqlalchemy import bindparam, create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.orm import Session
from sqlalchemy.pool import NullPool
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal

CSV_COLUMNS = (
    "sku",
    "product_name",
    "category_id",
    "supplier_id",
    "unit_price",
    "unit_cost",
    "attributes",
)
OCTOBER_FIELDS = (
    "order_id",
    "customer_id",
    "store_id",
    "channel",
    "order_date",
    "status",
    "shipped_date",
)


class ImportedProduct(TypedDict):
    sku: str
    product_name: str
    category_id: int
    supplier_id: int | None
    unit_price: Decimal
    unit_cost: Decimal
    attributes: dict[str, object]


def parse_integer(value: str, column: str, line_number: int) -> int:
    try:
        parsed = int(value)
    except ValueError as error:
        raise ValueError(
            f"CSV red {line_number}: kolona {column!r} nije ceo broj: {value!r}"
        ) from error
    if parsed <= 0:
        raise ValueError(
            f"CSV red {line_number}: kolona {column!r} mora biti pozitivna."
        )
    return parsed


def parse_decimal(value: str, column: str, line_number: int) -> Decimal:
    try:
        parsed = Decimal(value)
    except InvalidOperation as error:
        raise ValueError(
            f"CSV red {line_number}: kolona {column!r} nije validan decimalni broj: {value!r}"
        ) from error
    if not parsed.is_finite():
        raise ValueError(
            f"CSV red {line_number}: kolona {column!r} mora biti konačan broj."
        )
    return parsed


def read_products(source_csv: Path) -> list[ImportedProduct]:
    products: list[ImportedProduct] = []
    seen_skus: set[str] = set()

    with source_csv.open("r", encoding="utf-8", newline="") as input_file:
        reader = csv.reader(input_file)
        header = next(reader, None)
        if header != list(CSV_COLUMNS):
            raise ValueError(
                f"Neočekivano CSV zaglavlje: očekivano {CSV_COLUMNS}, dobijeno {header}."
            )

        for line_number, values in enumerate(reader, start=2):
            if len(values) != len(CSV_COLUMNS):
                raise ValueError(
                    f"CSV red {line_number}: očekivano je {len(CSV_COLUMNS)} polja, "
                    f"a dobijeno {len(values)}."
                )

            row = dict(zip(CSV_COLUMNS, values, strict=True))
            sku = row["sku"].strip()
            product_name = row["product_name"].strip()
            if not sku or not product_name:
                raise ValueError(
                    f"CSV red {line_number}: SKU i naziv proizvoda su obavezni."
                )
            if sku in seen_skus:
                raise ValueError(f"CSV red {line_number}: SKU {sku!r} se ponavlja.")
            seen_skus.add(sku)

            supplier_id_text = row["supplier_id"].strip()
            supplier_id = (
                parse_integer(supplier_id_text, "supplier_id", line_number)
                if supplier_id_text
                else None
            )
            unit_price = parse_decimal(row["unit_price"], "unit_price", line_number)
            unit_cost = parse_decimal(row["unit_cost"], "unit_cost", line_number)
            if unit_price <= 0 or unit_cost < 0:
                raise ValueError(
                    f"CSV red {line_number}: cena mora biti pozitivna, a trošak nenegativan."
                )

            try:
                attributes_value = json.loads(row["attributes"])
            except json.JSONDecodeError as error:
                raise ValueError(
                    f"CSV red {line_number}: attributes nije validan JSON."
                ) from error
            if not isinstance(attributes_value, dict):
                raise ValueError(
                    f"CSV red {line_number}: attributes mora biti JSON objekat."
                )
            attributes: dict[str, object] = {
                str(key): value for key, value in attributes_value.items()
            }

            products.append(
                {
                    "sku": sku,
                    "product_name": product_name,
                    "category_id": parse_integer(
                        row["category_id"], "category_id", line_number
                    ),
                    "supplier_id": supplier_id,
                    "unit_price": unit_price,
                    "unit_cost": unit_cost,
                    "attributes": attributes,
                }
            )

    if not products:
        raise ValueError(f"CSV fajl nema redove podataka: {source_csv}")
    return products


def verify_brightwater_references(
    session: Session,
    products: list[ImportedProduct],
) -> None:
    category_ids = {product["category_id"] for product in products}
    supplier_ids = {
        product["supplier_id"]
        for product in products
        if product["supplier_id"] is not None
    }

    category_query = text(
        "SELECT category_id FROM categories WHERE category_id IN :ids"
    ).bindparams(bindparam("ids", expanding=True))
    existing_categories = {
        int(value)
        for value in session.execute(
            category_query,
            {"ids": sorted(category_ids)},
        ).scalars()
    }
    missing_categories = sorted(category_ids - existing_categories)
    if missing_categories:
        raise ValueError(
            f"CSV sadrži category_id vrednosti koje ne postoje u Brightwater-u: "
            f"{missing_categories}"
        )

    if supplier_ids:
        supplier_query = text(
            "SELECT supplier_id FROM suppliers WHERE supplier_id IN :ids"
        ).bindparams(bindparam("ids", expanding=True))
        existing_suppliers = {
            int(value)
            for value in session.execute(
                supplier_query,
                {"ids": sorted(supplier_ids)},
            ).scalars()
        }
        missing_suppliers = sorted(supplier_ids - existing_suppliers)
        if missing_suppliers:
            raise ValueError(
                f"CSV sadrži supplier_id vrednosti koje ne postoje u Brightwater-u: "
                f"{missing_suppliers}"
            )


def assert_connection_target(
    session: Session,
    expected_database: str,
    expected_read_only: str,
) -> None:
    identity = session.execute(text("""
            SELECT
                current_database() AS database_name,
                current_setting('port') AS server_port,
                current_setting('transaction_read_only') AS transaction_read_only
            """)).mappings().one()
    if (
        identity["database_name"] != expected_database
        or identity["server_port"] != "5433"
        or identity["transaction_read_only"] != expected_read_only
    ):
        raise RuntimeError(
            "Neočekivana PostgreSQL konekcija: "
            f"database={identity['database_name']!r}, "
            f"port={identity['server_port']!r}, "
            f"transaction_read_only={identity['transaction_read_only']!r}."
        )


def export_brightwater(output_directory: Path) -> None:
    output_directory.mkdir(parents=True, exist_ok=True)
    october_csv = output_directory / "october_orders.csv"
    stores_json = output_directory / "stores.json"
    existing_files = [path for path in (october_csv, stores_json) if path.exists()]
    if existing_files:
        raise FileExistsError(
            "Izlazni fajl već postoji; premesti ga ili ukloni pre ponovnog izvoza: "
            + ", ".join(str(path) for path in existing_files)
        )

    with SessionLocal() as session:
        assert_connection_target(
            session,
            expected_database="brightwater_postgresql_practice",
            expected_read_only="on",
        )

        october_rows = (
            session.execute(
                text("""
                    SELECT
                        order_id,
                        customer_id,
                        store_id,
                        channel,
                        order_date,
                        status,
                        shipped_date
                    FROM orders
                    WHERE order_date >= :start_date
                      AND order_date < :end_date
                    ORDER BY order_id
                    """),
                {
                    "start_date": "2026-10-01",
                    "end_date": "2026-11-01",
                },
            )
            .mappings()
            .all()
        )
        store_rows = session.execute(text("""
                    SELECT store_id, store_name, city, state, opened_on, sq_ft
                    FROM stores
                    ORDER BY store_id
                    """)).mappings().all()

        with october_csv.open("x", encoding="utf-8", newline="") as output_file:
            writer = csv.DictWriter(output_file, fieldnames=OCTOBER_FIELDS)
            writer.writeheader()
            writer.writerows(dict(row) for row in october_rows)

        with stores_json.open("x", encoding="utf-8") as output_file:
            json.dump(
                [dict(row) for row in store_rows],
                output_file,
                ensure_ascii=False,
                indent=2,
                default=str,
            )

        print(f"Brightwater CSV redovi: {len(october_rows)}; fajl: {october_csv}")
        print(f"Brightwater prodavnice: {len(store_rows)}; JSON: {stores_json}")


def stage_products_in_sql_learning(products: list[ImportedProduct]) -> None:
    database_url = URL.create(
        "postgresql+psycopg",
        database="sql_learning",
        query={"host": "/var/run/postgresql", "port": "5433"},
    )
    engine = create_engine(database_url, poolclass=NullPool)
    try:
        with engine.begin() as connection:
            identity = connection.execute(text("""
                    SELECT
                        current_database() AS database_name,
                        current_setting('port') AS server_port,
                        current_setting('transaction_read_only') AS transaction_read_only
                    """)).mappings().one()
            if (
                identity["database_name"] != "sql_learning"
                or identity["server_port"] != "5433"
                or identity["transaction_read_only"] != "off"
            ):
                raise RuntimeError(
                    "Staging zahtev zahteva sql_learning na portu 5433 u read-write "
                    f"transakciji; dobijeno {dict(identity)}."
                )

            connection.exec_driver_sql("""
                CREATE TEMP TABLE imported_products_staging (
                    sku text NOT NULL,
                    product_name text NOT NULL,
                    category_id integer NOT NULL,
                    supplier_id integer,
                    unit_price numeric(10, 2) NOT NULL,
                    unit_cost numeric(10, 2) NOT NULL,
                    attributes jsonb NOT NULL
                ) ON COMMIT DROP
                """)

            parameters: list[dict[str, Any]] = [
                {
                    "sku": product["sku"],
                    "product_name": product["product_name"],
                    "category_id": product["category_id"],
                    "supplier_id": product["supplier_id"],
                    "unit_price": product["unit_price"],
                    "unit_cost": product["unit_cost"],
                    "attributes": json.dumps(
                        product["attributes"],
                        ensure_ascii=False,
                        allow_nan=False,
                    ),
                }
                for product in products
            ]
            connection.execute(
                text("""
                    INSERT INTO imported_products_staging (
                        sku,
                        product_name,
                        category_id,
                        supplier_id,
                        unit_price,
                        unit_cost,
                        attributes
                    ) VALUES (
                        :sku,
                        :product_name,
                        :category_id,
                        :supplier_id,
                        :unit_price,
                        :unit_cost,
                        CAST(:attributes AS jsonb)
                    )
                    """),
                parameters,
            )

            summary = connection.execute(text("""
                    SELECT
                        COUNT(*) AS row_count,
                        COUNT(DISTINCT sku) AS unique_skus,
                        COUNT(*) FILTER (WHERE unit_price <= 0) AS invalid_prices,
                        COUNT(*) FILTER (WHERE unit_cost < 0) AS invalid_costs,
                        COUNT(*) FILTER (
                            WHERE jsonb_typeof(attributes) <> 'object'
                        ) AS invalid_attribute_shapes
                    FROM imported_products_staging
                    """)).mappings().one()
            if (
                summary["row_count"] != len(products)
                or summary["unique_skus"] != len(products)
                or summary["invalid_prices"] != 0
                or summary["invalid_costs"] != 0
                or summary["invalid_attribute_shapes"] != 0
            ):
                raise ValueError(
                    f"PostgreSQL staging validacija nije prošla: {dict(summary)}"
                )

            print(
                f"sql_learning TEMP staging redovi: {summary['row_count']}; "
                f"jedinstveni SKU: {summary['unique_skus']}."
            )
            print("Transakcija će potvrditi samo TEMP tabelu sa ON COMMIT DROP.")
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
        / "new_products.csv"
    )
    if not source_csv.is_file():
        raise FileNotFoundError(f"Nedostaje ulazni CSV fajl: {source_csv}")

    products = read_products(source_csv)
    output_directory = (
        repository_root
        / "fast-api-course-my-work"
        / "postgresql_for_beginners"
        / "playground"
        / "exports"
        / "12_01_sqlalchemy"
    )

    with SessionLocal() as session:
        assert_connection_target(
            session,
            expected_database="brightwater_postgresql_practice",
            expected_read_only="on",
        )
        verify_brightwater_references(session, products)
        print("Brightwater reference provere za kategorije i dobavljače su prošle.")

    export_brightwater(output_directory)
    stage_products_in_sql_learning(products)


if __name__ == "__main__":
    main()
