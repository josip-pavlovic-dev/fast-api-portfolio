from collections.abc import Sequence
from typing import Any

from sqlalchemy import text
from sqlalchemy.engine import Row
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal


def print_plan(label: str, rows: Sequence[Row[Any]]) -> None:
    print(label)
    for row in rows:
        print(row[0])


def main() -> None:
    with SessionLocal() as session:
        indexes = session.execute(text("""
                SELECT tablename, indexname, indexdef
                FROM pg_indexes
                WHERE schemaname = 'public'
                  AND tablename IN ('orders', 'products')
                ORDER BY tablename, indexname
                """)).all()
        print("Postojeći indeksi za products i orders:")
        for row in indexes:
            print(tuple(row))

        product_pk_plan = session.execute(
            text("""
                EXPLAIN (COSTS OFF)
                SELECT product_id, product_name
                FROM products
                WHERE product_id = :product_id
                """),
            {"product_id": 41},
        ).all()
        print_plan("Plan za product_id = 41:", product_pk_plan)

        product_pk_actual = session.execute(
            text("""
                EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
                SELECT product_id, product_name
                FROM products
                WHERE product_id = :product_id
                """),
            {"product_id": 41},
        ).all()
        print_plan("Stvarni plan za product_id = 41:", product_pk_actual)

        category_plan = session.execute(
            text("""
                EXPLAIN (COSTS OFF)
                SELECT product_id, product_name
                FROM products
                WHERE category_id = :category_id
                """),
            {"category_id": 6},
        ).all()
        print_plan("Plan za category_id = 6:", category_plan)

        customer_plan = session.execute(
            text("""
                EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
                SELECT order_id, order_date
                FROM orders
                WHERE customer_id = :customer_id
                """),
            {"customer_id": 250},
        ).all()
        print_plan("Stvarni plan za customer_id = 250:", customer_plan)

        date_plan = session.execute(text("""
                EXPLAIN (COSTS OFF)
                SELECT order_id, order_date
                FROM orders
                WHERE order_date >= DATE '2026-01-01'
                  AND order_date < DATE '2026-02-01'
                """)).all()
        print_plan("Plan za opseg order_date:", date_plan)


if __name__ == "__main__":
    main()
