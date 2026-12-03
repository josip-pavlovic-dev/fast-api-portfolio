import csv
from pathlib import Path

from sqlalchemy import text
from sqlalchemy_brightwater.db.database import SessionLocal


def write_csv(
    path: Path,
    fieldnames: list[str],
    rows: list[dict[str, object]],
) -> None:
    with path.open("w", encoding="utf-8", newline="") as output_file:
        writer = csv.DictWriter(
            output_file,
            fieldnames=fieldnames,
            extrasaction="ignore",
        )
        writer.writeheader()
        writer.writerows(rows)


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    playground_dir = course_dir / "playground"

    with SessionLocal() as session:
        latest_order = session.execute(
            text("SELECT MAX(order_date) FROM orders")
        ).scalar_one_or_none()

        if not isinstance(latest_order, str) or not latest_order:
            raise RuntimeError(
                "Brightwater baza nema MAX(order_date); report nije mogao "
                "da odredi poslednji datum"
            )

        params = {"latest_order": latest_order}

        revenue_rows = [
            dict(row)
            for row in session.execute(
                text("""
                    SELECT
                        'Revenue, last 7 days' AS measure,
                        ROUND(
                            COALESCE(
                                SUM(
                                    oi.quantity
                                    * oi.unit_price
                                    * (1 - oi.discount)
                                ),
                                0
                            ),
                            2
                        ) AS value
                    FROM orders AS o
                    JOIN order_items AS oi
                      ON oi.order_id = o.order_id
                    WHERE o.status <> 'Cancelled'
                      AND o.order_date >
                          date(:latest_order, '-7 days')
                    """),
                params,
            )
            .mappings()
            .all()
        ]

        channel_rows = [
            dict(row)
            for row in session.execute(
                text("""
                    SELECT
                        channel,
                        COUNT(*) AS orders
                    FROM orders
                    WHERE order_date >
                          date(:latest_order, '-7 days')
                    GROUP BY channel
                    ORDER BY orders DESC, channel
                    """),
                params,
            )
            .mappings()
            .all()
        ]

        product_rows = [
            dict(row)
            for row in session.execute(
                text("""
                    SELECT
                        p.product_name,
                        SUM(oi.quantity) AS units
                    FROM orders AS o
                    JOIN order_items AS oi
                      ON oi.order_id = o.order_id
                    JOIN products AS p
                      ON p.product_id = oi.product_id
                    WHERE o.status <> 'Cancelled'
                      AND o.order_date >
                          date(:latest_order, '-7 days')
                    GROUP BY p.product_name
                    ORDER BY units DESC, p.product_name
                    LIMIT 5
                    """),
                params,
            )
            .mappings()
            .all()
        ]

        discontinued_rows = [dict(row) for row in session.execute(text("""
                    SELECT
                        product_id,
                        sku,
                        product_name,
                        category_id,
                        unit_price
                    FROM products
                    WHERE discontinued = 1
                    ORDER BY product_name
                    """)).mappings().all()]

    write_csv(
        playground_dir / "weekly_revenue.csv",
        ["measure", "value"],
        revenue_rows,
    )
    write_csv(
        playground_dir / "weekly_orders_by_channel.csv",
        ["channel", "orders"],
        channel_rows,
    )
    write_csv(
        playground_dir / "weekly_top_products.csv",
        ["product_name", "units"],
        product_rows,
    )
    write_csv(
        playground_dir / "discontinued_products.csv",
        ["product_id", "sku", "product_name", "category_id", "unit_price"],
        discontinued_rows,
    )

    print("Latest Brightwater order date:", latest_order)
    print("Revenue rows:", len(revenue_rows))
    print("Channel rows:", len(channel_rows))
    print("Top product rows:", len(product_rows))
    print("Discontinued product rows:", len(discontinued_rows))
    print("CSV output folder:", playground_dir)


if __name__ == "__main__":
    main()
