from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category, Order, OrderItem, Product, Store


def main() -> None:
    line_revenue = OrderItem.quantity * OrderItem.unit_price * (1 - OrderItem.discount)
    month = func.strftime("%Y-%m", Order.order_date)

    monthly_sales = (
        select(
            month.label("month"),
            func.round(func.sum(line_revenue), 2).label("revenue"),
            func.count(func.distinct(Order.order_id)).label("order_count"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(
            Order.status != "Cancelled",
            Order.order_date >= "2025-01-01",
        )
        .group_by(month)
        .order_by(month)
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
    channel_share = (
        select(
            Order.channel,
            func.count().label("order_count"),
            func.round(func.count() * 100.0 / total_orders, 1).label("share_percent"),
        )
        .group_by(Order.channel)
        .order_by(func.count().desc(), Order.channel)
    )

    year = func.strftime("%Y", Order.order_date)
    store_year_sales = (
        select(
            Order.store_id.label("store_id"),
            year.label("year"),
            func.sum(line_revenue).label("revenue"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(Order.store_id.is_not(None), Order.status != "Cancelled")
        .group_by(Order.store_id, year)
        .cte("store_year_sales")
    )
    store_year_report = (
        select(
            Store.store_name,
            store_year_sales.c.year,
            func.round(store_year_sales.c.revenue, 2).label("revenue"),
        )
        .join(store_year_sales, store_year_sales.c.store_id == Store.store_id)
        .order_by(store_year_sales.c.year, Store.store_id)
    )

    with SessionLocal() as session:
        print(session.execute(monthly_sales).all())
        print(session.execute(category_sales).all())
        print(session.execute(channel_share).all())
        print(session.execute(store_year_report).all())


if __name__ == "__main__":
    main()
