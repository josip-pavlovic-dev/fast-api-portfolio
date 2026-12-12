from __future__ import annotations

from datetime import date
from decimal import Decimal

from sqlalchemy import Integer, Numeric, cast, extract, func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import (
    Category,
    Order,
    OrderItem,
    Product,
    Store,
)


def main() -> None:
    line_revenue = (
        OrderItem.quantity
        * OrderItem.unit_price
        * (Decimal("1") - OrderItem.discount)
    )

    month_start = func.date_trunc("month", Order.order_date)
    month_label = func.to_char(month_start, "YYYY-MM")
    monthly_sales = (
        select(
            month_label.label("month"),
            func.round(func.sum(line_revenue), 2).label("revenue"),
            func.count(func.distinct(Order.order_id)).label("order_count"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(
            Order.status != "Cancelled",
            Order.order_date >= date(2025, 1, 1),
        )
        .group_by(month_start)
        .order_by(month_start)
    )

    category_sales = (
        select(
            Category.category_id,
            Category.category_name,
            func.round(func.sum(line_revenue), 2).label("revenue"),
        )
        .select_from(OrderItem)
        .join(Product, Product.product_id == OrderItem.product_id)
        .join(Category, Category.category_id == Product.category_id)
        .join(Order, Order.order_id == OrderItem.order_id)
        .where(Order.status != "Cancelled")
        .group_by(Category.category_id, Category.category_name)
        .order_by(func.sum(line_revenue).desc(), Category.category_id)
    )

    total_orders = select(func.count()).select_from(Order).scalar_subquery()
    channel_order_count = func.count()
    channel_share = (
        select(
            Order.channel,
            channel_order_count.label("order_count"),
            func.round(
                cast(channel_order_count, Numeric) * Decimal("100")
                / total_orders,
                1,
            ).label("order_share_percent"),
        )
        .group_by(Order.channel)
        .order_by(channel_order_count.desc(), Order.channel)
    )

    order_year = cast(extract("year", Order.order_date), Integer)
    annual_sales = (
        select(
            order_year.label("year"),
            func.min(Order.order_date).label("first_order_date"),
            func.max(Order.order_date).label("last_order_date"),
            func.round(func.sum(line_revenue), 2).label("revenue"),
            func.count(func.distinct(Order.order_id)).label("order_count"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(
            Order.status != "Cancelled",
            Order.order_date >= date(2025, 1, 1),
        )
        .group_by(order_year)
        .order_by(order_year)
    )

    store_year_sales = (
        select(
            Order.store_id.label("store_id"),
            order_year.label("year"),
            func.sum(line_revenue).label("revenue"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(
            Order.store_id.is_not(None),
            Order.status != "Cancelled",
        )
        .group_by(Order.store_id, order_year)
        .cte("store_year_sales")
    )
    store_year_report = (
        select(
            Store.store_name,
            store_year_sales.c.year,
            func.round(store_year_sales.c.revenue, 2).label("revenue"),
        )
        .select_from(store_year_sales)
        .join(Store, Store.store_id == store_year_sales.c.store_id)
        .order_by(store_year_sales.c.year, Store.store_id)
    )

    with SessionLocal() as session:
        print("Mesečni prihod i broj porudžbina")
        for row in session.execute(monthly_sales):
            print(row)

        print("\nPrihod po kategoriji")
        for row in session.execute(category_sales):
            print(row)

        print("\nUdeo svih porudžbina po kanalu")
        for row in session.execute(channel_share):
            print(row)

        print("\nGodišnji sažetak")
        for row in session.execute(annual_sales):
            print(row)

        print("\nPrihod po prodavnici i godini")
        for row in session.execute(store_year_report):
            print(row)


if __name__ == "__main__":
    main()
