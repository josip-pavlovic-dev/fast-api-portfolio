import csv
import json
from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy_brightwater.db.database import SessionLocal


def required_csv_value(row: dict[str, str | None], key: str) -> str:
    value = row.get(key)
    if value is None:
        raise ValueError(f"CSV fajl nema vrednost za kolonu '{key}'")
    return value


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    playground_dir = course_dir / "playground"
    source_csv = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "new_products.csv"
    )
    october_csv = playground_dir / "october_orders.csv"
    stores_json = playground_dir / "stores.json"

    if not source_csv.exists():
        raise FileNotFoundError(f"Nedostaje izvorni CSV fajl: {source_csv}")

    with SessionLocal() as session:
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
                WHERE order_date >= :start
                  AND order_date < :end
                ORDER BY order_id
                """),
                {
                    "start": "2026-10-01",
                    "end": "2026-11-01",
                },
            )
            .mappings()
            .all()
        )

        october_fields = [
            "order_id",
            "customer_id",
            "store_id",
            "channel",
            "order_date",
            "status",
            "shipped_date",
        ]
        with october_csv.open(
            "w",
            encoding="utf-8",
            newline="",
        ) as output_file:
            writer = csv.DictWriter(
                output_file,
                fieldnames=october_fields,
                extrasaction="ignore",
            )
            writer.writeheader()
            writer.writerows(dict(row) for row in october_rows)

        stores = (
            session.execute(
                text("""
                SELECT
                    store_id,
                    store_name,
                    city,
                    state,
                    opened_on,
                    sq_ft
                FROM stores
                ORDER BY store_id
                """)
            )
            .mappings()
            .all()
        )

        with stores_json.open("w", encoding="utf-8") as output_file:
            json.dump(
                [dict(row) for row in stores],
                output_file,
                ensure_ascii=False,
                indent=2,
            )

        print(
            "Izvezeni oktobarski redovi:",
            len(october_rows),
        )
        print(
            "Izvezeni proizvodi:",
            "SQLAlchemy primer uvozi 5 redova iz new_products.csv",
        )
        print("Izvezene prodavnice:", len(stores))
        print("CSV:", october_csv)
        print("JSON:", stores_json)

    memory_engine = create_engine("sqlite+pysqlite:///:memory:")

    with memory_engine.begin() as connection:
        connection.exec_driver_sql("""
            CREATE TABLE new_products_text (
                sku TEXT,
                product_name TEXT,
                category_id TEXT,
                supplier_id TEXT,
                unit_price TEXT,
                unit_cost TEXT,
                attributes TEXT
            )
            """)

        with source_csv.open(
            "r",
            encoding="utf-8",
            newline="",
        ) as input_file:
            reader = csv.DictReader(input_file)
            text_params: list[dict[str, str]] = []
            typed_params: list[dict[str, object]] = []

            for source_row in reader:
                sku = required_csv_value(source_row, "sku")
                product_name = required_csv_value(
                    source_row,
                    "product_name",
                )
                category_id = required_csv_value(
                    source_row,
                    "category_id",
                )
                supplier_id = required_csv_value(
                    source_row,
                    "supplier_id",
                )
                unit_price = required_csv_value(
                    source_row,
                    "unit_price",
                )
                unit_cost = required_csv_value(
                    source_row,
                    "unit_cost",
                )
                attributes = required_csv_value(
                    source_row,
                    "attributes",
                )

                text_params.append(
                    {
                        "sku": sku,
                        "product_name": product_name,
                        "category_id": category_id,
                        "supplier_id": supplier_id,
                        "unit_price": unit_price,
                        "unit_cost": unit_cost,
                        "attributes": attributes,
                    }
                )
                typed_params.append(
                    {
                        "sku": sku,
                        "product_name": product_name,
                        "category_id": int(category_id),
                        "supplier_id": int(supplier_id),
                        "unit_price": float(unit_price),
                        "unit_cost": float(unit_cost),
                        "attributes": attributes,
                    }
                )

        connection.execute(
            text("""
                INSERT INTO new_products_text (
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
                    :attributes
                )
                """),
            text_params,
        )

        connection.exec_driver_sql("""
            CREATE TABLE new_products_typed (
                sku TEXT PRIMARY KEY,
                product_name TEXT NOT NULL,
                category_id INTEGER NOT NULL,
                supplier_id INTEGER,
                unit_price REAL NOT NULL,
                unit_cost REAL NOT NULL,
                attributes TEXT CHECK(json_valid(attributes))
            )
            """)

        connection.execute(
            text("""
                INSERT INTO new_products_typed (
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
                    :attributes
                )
                """),
            typed_params,
        )

        text_rows = connection.execute(
            text("""
                SELECT
                    typeof(category_id) AS category_type,
                    typeof(unit_price) AS price_type
                FROM new_products_text
                LIMIT 1
                """)
        ).one()
        print("TEXT staging storage:", tuple(text_rows))

        typed_rows = connection.execute(
            text("""
                SELECT
                    sku,
                    typeof(category_id) AS category_type,
                    typeof(unit_price) AS price_type,
                    json_valid(attributes) AS valid_json
                FROM new_products_typed
                ORDER BY sku
                """)
        ).all()
        print("Tipizirani uvoz:")
        for row in typed_rows:
            print(tuple(row))

        typed_count = connection.execute(
            text("SELECT COUNT(*) AS typed_count FROM new_products_typed")
        ).scalar_one()
        print("Tipizirani broj redova:", typed_count)

    memory_engine.dispose()


if __name__ == "__main__":
    main()
