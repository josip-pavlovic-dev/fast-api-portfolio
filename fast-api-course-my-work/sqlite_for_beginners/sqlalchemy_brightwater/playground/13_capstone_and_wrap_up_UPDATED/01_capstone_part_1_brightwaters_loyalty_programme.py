import shutil
from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    source_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "brightwater.db"
    )
    practice_db = (
        course_dir / "playground" / "capstone" / "13_01" / "brightwater_capstone.db"
    )

    if not source_db.exists():
        raise FileNotFoundError(f"Nedostaje Brightwater source baza: {source_db}")

    practice_db.parent.mkdir(parents=True, exist_ok=True)
    if not practice_db.exists():
        shutil.copy2(source_db, practice_db)

    practice_url = URL.create(
        "sqlite+pysqlite",
        database=str(practice_db),
    )
    engine = create_engine(practice_url)

    top_15_query = text("""
        WITH c AS (
            SELECT
                o.customer_id,
                COUNT(DISTINCT o.order_id) AS orders,
                ROUND(
                    SUM(
                        oi.quantity
                        * oi.unit_price
                        * (1 - oi.discount)
                    ),
                    2
                ) AS spend,
                MAX(o.order_date) AS last_order
            FROM orders AS o
            JOIN order_items AS oi
              ON oi.order_id = o.order_id
            WHERE o.customer_id IS NOT NULL
              AND o.status <> 'Cancelled'
            GROUP BY o.customer_id
        )
        SELECT
            cu.customer_id,
            cu.first_name,
            cu.last_name,
            c.orders,
            c.spend,
            c.last_order,
            NTILE(4) OVER (
                ORDER BY c.spend DESC
            ) AS spend_quartile
        FROM c
        JOIN customers AS cu
          ON cu.customer_id = c.customer_id
        ORDER BY c.spend DESC
        LIMIT 15
    """)

    current_tiers_query = text("""
        WITH c AS (
            SELECT
                o.customer_id,
                SUM(
                    oi.quantity
                    * oi.unit_price
                    * (1 - oi.discount)
                ) AS spend
            FROM orders AS o
            JOIN order_items AS oi
              ON oi.order_id = o.order_id
            WHERE o.customer_id IS NOT NULL
              AND o.status <> 'Cancelled'
            GROUP BY o.customer_id
        )
        SELECT
            COALESCE(cu.loyalty_tier, '(no tier)') AS current_tier,
            COUNT(*) AS customers,
            ROUND(AVG(c.spend), 2) AS avg_spend
        FROM c
        JOIN customers AS cu
          ON cu.customer_id = c.customer_id
        GROUP BY cu.loyalty_tier
        ORDER BY avg_spend DESC
    """)

    proposed_tiers_query = text("""
        WITH c AS (
            SELECT
                o.customer_id,
                SUM(
                    oi.quantity
                    * oi.unit_price
                    * (1 - oi.discount)
                ) AS spend
            FROM orders AS o
            JOIN order_items AS oi
              ON oi.order_id = o.order_id
            WHERE o.customer_id IS NOT NULL
              AND o.status <> 'Cancelled'
              AND o.order_date >= date(:cutoff, '-12 months')
            GROUP BY o.customer_id
        )
        SELECT
            CASE
                WHEN spend >= :gold_threshold THEN 'Gold'
                WHEN spend >= :silver_threshold THEN 'Silver'
                ELSE 'Bronze'
            END AS new_tier,
            COUNT(*) AS customers,
            ROUND(AVG(spend), 2) AS avg_spend
        FROM c
        GROUP BY new_tier
        ORDER BY avg_spend DESC
    """)

    view_sql = """
        CREATE VIEW v_loyalty_proposal AS
        WITH c AS (
            SELECT
                o.customer_id,
                SUM(
                    oi.quantity
                    * oi.unit_price
                    * (1 - oi.discount)
                ) AS spend
            FROM orders AS o
            JOIN order_items AS oi
              ON oi.order_id = o.order_id
            WHERE o.customer_id IS NOT NULL
              AND o.status <> 'Cancelled'
              AND o.order_date >= date('2026-10-31', '-12 months')
            GROUP BY o.customer_id
        )
        SELECT
            cu.customer_id,
            cu.first_name,
            cu.last_name,
            cu.loyalty_tier AS current_tier,
            CASE
                WHEN spend >= 4000 THEN 'Gold'
                WHEN spend >= 1500 THEN 'Silver'
                ELSE 'Bronze'
            END AS new_tier,
            ROUND(spend, 2) AS spend
        FROM c
        JOIN customers AS cu
          ON cu.customer_id = c.customer_id
    """

    with engine.begin() as connection:
        connection.exec_driver_sql("DROP VIEW IF EXISTS v_loyalty_proposal")
        connection.exec_driver_sql(view_sql)

        top_15 = connection.execute(top_15_query).mappings().all()

        current_tiers = connection.execute(current_tiers_query).mappings().all()

        proposed_tiers = (
            connection.execute(
                proposed_tiers_query,
                {
                    "cutoff": "2026-10-31",
                    "gold_threshold": 4000,
                    "silver_threshold": 1500,
                },
            )
            .mappings()
            .all()
        )

        proposed_3500 = (
            connection.execute(
                proposed_tiers_query,
                {
                    "cutoff": "2026-10-31",
                    "gold_threshold": 3500,
                    "silver_threshold": 1500,
                },
            )
            .mappings()
            .all()
        )

        transition_matrix = connection.execute(text("""
                SELECT
                    COALESCE(current_tier, '(no tier)') AS current_tier,
                    new_tier,
                    COUNT(*) AS customers
                FROM v_loyalty_proposal
                GROUP BY current_tier, new_tier
                ORDER BY current_tier, new_tier
            """)).mappings().all()

        proposal_validation = connection.execute(text("""
                SELECT
                    COUNT(*) AS proposal_rows,
                    ROUND(SUM(spend), 2) AS proposal_spend
                FROM v_loyalty_proposal
            """)).mappings().one()

        integrity_check = connection.exec_driver_sql("PRAGMA integrity_check").scalar()

        print("Brightwater capstone database:", practice_db)
        print("Integrity check:", integrity_check)

        print("Top 15:")
        for row in top_15:
            print(dict(row))

        print("Current tiers:")
        for row in current_tiers:
            print(dict(row))

        print("Proposed 4000/1500 tiers:")
        for row in proposed_tiers:
            print(dict(row))

        print("Exercise 3500/1500 tiers:")
        for row in proposed_3500:
            print(dict(row))

        print("Transition matrix:")
        for row in transition_matrix:
            print(dict(row))

        print("Proposal validation:", dict(proposal_validation))

    engine.dispose()


if __name__ == "__main__":
    main()
