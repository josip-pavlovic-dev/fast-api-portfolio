from __future__ import annotations

from sqlalchemy import text
from sqlalchemy.orm import Session
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal


def verify_connection(session: Session) -> dict[str, object]:
    identity = session.execute(text("""
            SELECT
                current_database() AS database_name,
                current_setting('port') AS server_port,
                (current_setting('server_version_num')::integer / 10000)
                    AS server_major_version,
                current_setting('transaction_read_only') AS transaction_read_only,
                current_setting('transaction_isolation') AS transaction_isolation
            """)).mappings().one()
    if (
        identity["database_name"] != "brightwater_postgresql_practice"
        or identity["server_port"] != "5433"
        or identity["server_major_version"] != 19
        or identity["transaction_read_only"] != "on"
        or identity["transaction_isolation"] != "repeatable read"
    ):
        raise RuntimeError(
            "Neočekivana konekcija ili režim transakcije: " f"{dict(identity)}"
        )
    return dict(identity)


def main() -> None:
    with SessionLocal() as session:
        session.execute(
            text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        )
        identity = verify_connection(session)
        database_stats = session.execute(text("""
                SELECT
                    numbackends AS current_connections,
                    xact_commit AS committed_transactions_since_stats_reset,
                    xact_rollback AS rolled_back_transactions_since_stats_reset,
                    deadlocks AS deadlocks_since_stats_reset,
                    temp_files AS temporary_files_since_stats_reset,
                    pg_size_pretty(pg_database_size(current_database()))
                        AS database_size
                FROM pg_stat_database
                WHERE datname = current_database()
                """)).mappings().one()
        table_stats = session.execute(text("""
                SELECT
                    relname AS table_name,
                    n_live_tup AS estimated_live_rows,
                    n_dead_tup AS estimated_dead_rows,
                    last_autovacuum,
                    last_autoanalyze
                FROM pg_stat_user_tables
                WHERE schemaname = 'public'
                ORDER BY relname
                """)).mappings().all()
        exact_counts = session.execute(text("""
                SELECT
                    (SELECT count(*) FROM customers) AS customers,
                    (SELECT count(*) FROM orders) AS orders,
                    (SELECT count(*) FROM products) AS products,
                    (SELECT count(*) FROM stores) AS stores,
                    (SELECT max(order_date) FROM orders) AS latest_order_date
                """)).mappings().one()
        unvalidated_constraints = session.execute(text("""
                SELECT
                    conrelid::regclass AS table_name,
                    conname AS constraint_name,
                    contype AS constraint_type
                FROM pg_constraint
                WHERE connamespace = 'public'::regnamespace
                  AND NOT convalidated
                ORDER BY table_name, constraint_name
                """)).mappings().all()
        data_checks = session.execute(text("""
                SELECT
                    'orders.customer_id_without_customer'::text AS check_name,
                    count(*)::bigint AS violation_count
                FROM orders AS o
                WHERE o.customer_id IS NOT NULL
                  AND NOT EXISTS (
                      SELECT 1
                      FROM customers AS c
                      WHERE c.customer_id = o.customer_id
                  )
                UNION ALL
                SELECT 'order_items.order_id_without_order', count(*)
                FROM order_items AS oi
                WHERE NOT EXISTS (
                    SELECT 1
                    FROM orders AS o
                    WHERE o.order_id = oi.order_id
                )
                UNION ALL
                SELECT 'order_items.product_id_without_product', count(*)
                FROM order_items AS oi
                WHERE NOT EXISTS (
                    SELECT 1
                    FROM products AS p
                    WHERE p.product_id = oi.product_id
                )
                UNION ALL
                SELECT 'products.unit_price_not_positive', count(*)
                FROM products
                WHERE unit_price <= 0
                UNION ALL
                SELECT 'order_items.quantity_not_positive', count(*)
                FROM order_items
                WHERE quantity <= 0
                ORDER BY check_name
                """)).mappings().all()

    print("Connection:", identity)
    print("Database statistics:", dict(database_stats))
    print("Estimated table statistics:", [dict(row) for row in table_stats])
    print("Exact critical counts:", dict(exact_counts))
    print("Unvalidated constraints:", [dict(row) for row in unvalidated_constraints])
    print("Data checks:", [dict(row) for row in data_checks])

    violations = [dict(row) for row in data_checks if row["violation_count"] != 0]
    if violations:
        raise RuntimeError(f"Health checks found data-rule violations: {violations}")


if __name__ == "__main__":
    main()
