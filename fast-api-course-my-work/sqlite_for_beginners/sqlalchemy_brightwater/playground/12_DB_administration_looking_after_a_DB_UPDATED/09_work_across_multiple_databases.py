from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    main_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "brightwater.db"
    )
    archive_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "archive.db"
    )

    if not main_db.exists():
        raise FileNotFoundError(f"Nedostaje main baza: {main_db}")
    if not archive_db.exists():
        raise FileNotFoundError(f"Nedostaje archive baza: {archive_db}")

    main_url = URL.create(
        "sqlite+pysqlite",
        database=main_db.as_uri(),
        query={"mode": "ro", "uri": "true"},
    )
    engine = create_engine(main_url)

    with engine.connect() as connection:
        connection.exec_driver_sql(
            "ATTACH DATABASE ? AS archive",
            (archive_db.as_uri() + "?mode=ro",),
        )

        counts = connection.execute(text("""
                SELECT
                    (SELECT COUNT(*) FROM main.orders) AS main_orders,
                    (SELECT COUNT(*) FROM archive.orders) AS archive_orders
                """)).mappings().one()

        combined_count = connection.execute(text("""
                SELECT COUNT(*)
                FROM (
                    SELECT order_id FROM main.orders
                    UNION ALL
                    SELECT order_id FROM archive.orders
                )
                """)).scalar_one()

        unique_count = connection.execute(text("""
                SELECT COUNT(*)
                FROM (
                    SELECT order_id FROM main.orders
                    UNION
                    SELECT order_id FROM archive.orders
                )
                """)).scalar_one()

        overlap_count = connection.execute(text("""
                SELECT COUNT(*)
                FROM (
                    SELECT order_id FROM main.orders
                    INTERSECT
                    SELECT order_id FROM archive.orders
                )
                """)).scalar_one()

        main_only_count = connection.execute(text("""
                SELECT COUNT(*)
                FROM (
                    SELECT order_id FROM main.orders
                    EXCEPT
                    SELECT order_id FROM archive.orders
                )
                """)).scalar_one()

        archive_only_count = connection.execute(text("""
                SELECT COUNT(*)
                FROM (
                    SELECT order_id FROM archive.orders
                    EXCEPT
                    SELECT order_id FROM main.orders
                )
                """)).scalar_one()

        archive_revenue = connection.execute(text("""
                SELECT
                    ROUND(
                        SUM(
                            oi.quantity
                            * oi.unit_price
                            * (1 - oi.discount)
                        ),
                        2
                    ) AS archive_revenue
                FROM archive.orders AS o
                JOIN archive.order_items AS oi
                  ON oi.order_id = o.order_id
                WHERE o.status <> 'Cancelled'
                """)).scalar_one()

        cross_db_rows = connection.execute(text("""
                SELECT
                    c.customer_id,
                    c.first_name,
                    c.last_name,
                    a.order_id,
                    a.order_date,
                    a.status
                FROM main.customers AS c
                JOIN archive.orders AS a
                  ON a.customer_id = c.customer_id
                ORDER BY a.order_date, a.order_id
                LIMIT 20
                """)).mappings().all()

        connection.exec_driver_sql("""
            CREATE TEMP TABLE combined_orders AS
            SELECT 'main' AS source, order_id, order_date, status
            FROM main.orders
            UNION ALL
            SELECT 'archive' AS source, order_id, order_date, status
            FROM archive.orders
            """)
        combined_source_counts = connection.execute(text("""
                SELECT source, COUNT(*) AS orders
                FROM combined_orders
                GROUP BY source
                ORDER BY source
                """)).mappings().all()

        print("Main/archive counts:", dict(counts))
        print("UNION ALL count:", combined_count)
        print("UNION unique count:", unique_count)
        print("INTERSECT overlap:", overlap_count)
        print("EXCEPT main only:", main_only_count)
        print("EXCEPT archive only:", archive_only_count)
        print("Archive revenue:", archive_revenue)
        print("Cross-database rows:")
        for row in cross_db_rows:
            print(dict(row))
        print("Combined source counts:")
        for row in combined_source_counts:
            print(dict(row))

        connection.exec_driver_sql("DETACH DATABASE archive")

    engine.dispose()


if __name__ == "__main__":
    main()
