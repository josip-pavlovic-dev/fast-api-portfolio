from datetime import date
from decimal import Decimal

from sqlalchemy import Date, Numeric, func, literal, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order, OrderItem


def main() -> None:
    month_start = func.date_trunc("month", Order.order_date).cast(Date)
    discount_factor = literal(Decimal("1.00"), type_=Numeric(5, 2)) - OrderItem.discount
    line_revenue = OrderItem.quantity * OrderItem.unit_price * discount_factor

    monthly_revenue = (
        select(
            month_start.label("month_start"),
            func.sum(line_revenue).label("revenue"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(Order.status != "Cancelled")
        .group_by(month_start)
        .cte("monthly_revenue")
    )

    monthly_totals = select(
        monthly_revenue.c.month_start,
        func.round(monthly_revenue.c.revenue, 2).label("revenue"),
        func.round(
            func.sum(monthly_revenue.c.revenue).over(
                order_by=monthly_revenue.c.month_start,
                rows=(None, 0),
            ),
            2,
        ).label("running_total"),
        func.round(
            func.avg(monthly_revenue.c.revenue).over(
                order_by=monthly_revenue.c.month_start,
                rows=(None, 0),
            ),
            2,
        ).label("running_average"),
        func.round(
            func.avg(monthly_revenue.c.revenue).over(
                order_by=monthly_revenue.c.month_start,
                rows=(-2, 0),
            ),
            2,
        ).label("moving_average_3m"),
    ).order_by(monthly_revenue.c.month_start)

    previous_revenue = (
        func.lag(monthly_revenue.c.revenue)
        .over(order_by=monthly_revenue.c.month_start)
        .label("previous_revenue")
    )
    monthly_with_previous = select(
        monthly_revenue.c.month_start,
        monthly_revenue.c.revenue,
        previous_revenue,
    ).cte("monthly_with_previous")
    growth_percentage = (
        (monthly_with_previous.c.revenue - monthly_with_previous.c.previous_revenue)
        * literal(Decimal("100"), type_=Numeric(10, 0))
        / func.nullif(monthly_with_previous.c.previous_revenue, 0)
    )
    monthly_growth = select(
        monthly_with_previous.c.month_start,
        func.round(monthly_with_previous.c.revenue, 2).label("revenue"),
        func.round(
            monthly_with_previous.c.previous_revenue,
            2,
        ).label("previous_revenue"),
        func.round(growth_percentage, 1).label("growth_pct"),
    ).order_by(monthly_with_previous.c.month_start)

    next_price = (
        func.lead(OrderItem.unit_price)
        .over(
            order_by=(
                Order.order_date,
                OrderItem.order_id,
                OrderItem.line_no,
            )
        )
        .label("next_price")
    )
    product_price_changes = (
        select(
            OrderItem.order_id,
            OrderItem.line_no,
            Order.order_date,
            OrderItem.unit_price,
            next_price,
        )
        .select_from(OrderItem)
        .join(Order, Order.order_id == OrderItem.order_id)
        .where(
            OrderItem.product_id == 7,
            Order.order_date.between(date(2026, 2, 20), date(2026, 3, 15)),
        )
        .order_by(Order.order_date, OrderItem.order_id, OrderItem.line_no)
    )

    monthly_store_orders = (
        select(
            Order.store_id.label("store_id"),
            month_start.label("month_start"),
            func.count().label("order_count"),
        )
        .where(
            Order.status != "Cancelled",
            Order.store_id.is_not(None),
        )
        .group_by(Order.store_id, month_start)
        .cte("monthly_store_orders")
    )
    running_store_orders = select(
        monthly_store_orders.c.store_id,
        monthly_store_orders.c.month_start,
        monthly_store_orders.c.order_count,
        func.sum(monthly_store_orders.c.order_count)
        .over(
            partition_by=monthly_store_orders.c.store_id,
            order_by=monthly_store_orders.c.month_start,
            rows=(None, 0),
        )
        .label("running_order_count"),
    ).order_by(
        monthly_store_orders.c.store_id,
        monthly_store_orders.c.month_start,
    )

    with SessionLocal() as session:
        monthly_rows = session.execute(monthly_totals).all()
        print("Tekući zbir i proseci; broj meseci:", len(monthly_rows))
        for row in monthly_rows[:6]:
            print(tuple(row))

        growth_rows = session.execute(monthly_growth).all()
        print("LAG i procenat promene; prvih šest meseci:")
        for row in growth_rows[:6]:
            print(tuple(row))

        price_rows = session.execute(product_price_changes).all()
        print("LEAD za cenu proizvoda 7:")
        for row in price_rows:
            print(tuple(row))

        store_rows = session.execute(running_store_orders).all()
        print("Kumulativne porudžbine po prodavnici; broj redova:", len(store_rows))
        for row in store_rows[:18]:
            print(tuple(row))


if __name__ == "__main__":
    main()
