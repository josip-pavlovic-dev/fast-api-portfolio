from __future__ import annotations

from datetime import date
from decimal import Decimal

from sqlalchemy import case, func, select

from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order, Product, Store


def main() -> None:
    price_band = case(
        (Product.unit_price >= Decimal("150.00"), "Premium"),
        (Product.unit_price >= Decimal("50.00"), "Mid-range"),
        else_="Budget",
    ).label("price_band")
    products_statement = (
        select(
            Product.product_id,
            Product.product_name,
            Product.unit_price,
            price_band,
        )
        .order_by(Product.unit_price.desc(), Product.product_id.asc())
        .limit(5)
    )
    product_counts_statement = select(
        func.count().label("all_products"),
        func.count(
            case((Product.unit_price >= Decimal("150.00"), 1))
        ).label("premium_case_count"),
        func.count(
            case((Product.unit_price >= Decimal("150.00"), 1), else_=0)
        ).label("incorrect_count"),
        func.count()
        .filter(Product.unit_price >= Decimal("150.00"))
        .label("premium_filter_count"),
    ).select_from(Product)
    status_stage = case(
        {
            "Delivered": "Done",
            "Cancelled": "Problem",
            "Returned": "Problem",
        },
        value=Order.status,
        else_="In progress",
    ).label("stage")
    recent_orders_statement = (
        select(Order.order_id, Order.order_date, Order.status, status_stage)
        .where(Order.order_date >= date(2026, 10, 25))
        .order_by(Order.order_date, Order.order_id)
    )
    size_band = case(
        (Store.sq_ft.is_(None), "Unknown"),
        (Store.sq_ft >= 12000, "Large"),
        (Store.sq_ft >= 10000, "Medium"),
        else_="Small",
    ).label("size_band")
    stores_statement = (
        select(Store.store_id, Store.store_name, Store.sq_ft, size_band)
        .order_by(Store.store_id)
    )

    with SessionLocal() as session:
        print("Pet najskupljih proizvoda sa CASE oznakom:")
        for product_row in session.execute(products_statement):
            print(product_row)

        print("COUNT(CASE), COUNT(CASE ELSE 0) i FILTER:")
        print(session.execute(product_counts_statement).one())

        recent_order_rows = session.execute(recent_orders_statement).all()
        print("Porudžbine od 2026-10-25:", len(recent_order_rows))
        print("Prvih pet porudžbina sa oznakom:")
        for recent_order_row in recent_order_rows[:5]:
            print(recent_order_row)

        print("Veličina prodavnica:")
        for store_size_row in session.execute(stores_statement):
            print(store_size_row)


if __name__ == "__main__":
    main()
