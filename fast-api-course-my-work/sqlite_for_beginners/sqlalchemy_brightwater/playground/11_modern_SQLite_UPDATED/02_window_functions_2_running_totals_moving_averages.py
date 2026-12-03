from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, OrderItem


def main() -> None:
    month = func.strftime("%Y-%m", Order.order_date)
    line_revenue = OrderItem.quantity * OrderItem.unit_price * (1 - OrderItem.discount)

    monthly = (
        select(
            month.label("month"),
            func.sum(line_revenue).label("revenue"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(Order.status != "Cancelled")
        .group_by(month)
        .cte("monthly_revenue")
    )

    running = select(
        monthly.c.month,
        func.round(monthly.c.revenue, 2).label("revenue"),
        func.round(
            func.sum(monthly.c.revenue).over(order_by=monthly.c.month),
            2,
        ).label("running_total"),
        func.round(
            func.avg(monthly.c.revenue).over(
                order_by=monthly.c.month,
                rows=(-2, 0),
            ),
            2,
        ).label("moving_avg_3m"),
    ).order_by(monthly.c.month)

    previous_revenue = (
        func.lag(monthly.c.revenue).over(order_by=monthly.c.month).label("prev_month")
    )

    growth = select(
        monthly.c.month,
        func.round(monthly.c.revenue, 2).label("revenue"),
        func.round(previous_revenue, 2).label("prev_month"),
        func.round(
            (monthly.c.revenue - previous_revenue)
            * 100.0
            / func.nullif(previous_revenue, 0),
            1,
        ).label("growth_pct"),
    ).order_by(monthly.c.month)

    lead_price = (
        func.lead(OrderItem.unit_price)
        .over(order_by=(Order.order_date, OrderItem.order_id))
        .label("next_price")
    )

    price_change = (
        select(
            OrderItem.order_id,
            Order.order_date,
            OrderItem.unit_price,
            lead_price,
        )
        .select_from(OrderItem)
        .join(Order, Order.order_id == OrderItem.order_id)
        .where(
            OrderItem.product_id == 7,
            Order.order_date >= "2026-02-20",
            Order.order_date <= "2026-03-15",
        )
        .order_by(Order.order_date, OrderItem.order_id)
    )

    monthly_store = (
        select(
            Order.store_id,
            month.label("month"),
            func.count(func.distinct(Order.order_id)).label("order_count"),
        )
        .where(
            Order.status != "Cancelled",
            Order.store_id.is_not(None),
        )
        .group_by(Order.store_id, month)
        .cte("monthly_store")
    )

    running_store_orders = select(
        monthly_store.c.store_id,
        monthly_store.c.month,
        monthly_store.c.order_count,
        func.sum(monthly_store.c.order_count)
        .over(
            partition_by=monthly_store.c.store_id,
            order_by=monthly_store.c.month,
        )
        .label("running_order_count"),
    ).order_by(monthly_store.c.store_id, monthly_store.c.month)

    with SessionLocal() as session:
        print("Running total i moving average:")
        for row in session.execute(running).all():
            print(tuple(row))

        print("LAG i rast:")
        for row in session.execute(growth).all():
            print(tuple(row))

        print("LEAD cena proizvoda 7:")
        for row in session.execute(price_change).all():
            print(tuple(row))

        print("Running total porudžbina po prodavnici:")
        for row in session.execute(running_store_orders).all():
            print(tuple(row))


if __name__ == "__main__":
    main()
