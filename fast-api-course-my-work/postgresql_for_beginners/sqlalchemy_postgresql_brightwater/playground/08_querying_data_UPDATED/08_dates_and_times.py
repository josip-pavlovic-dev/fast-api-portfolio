from __future__ import annotations

from datetime import date

from sqlalchemy import extract, func, select

from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order


def main() -> None:
    march_start = date(2026, 3, 1)
    april_start = date(2026, 4, 1)
    march_statement = (
        select(func.count())
        .select_from(Order)
        .where(
            Order.order_date >= march_start,
            Order.order_date < april_start,
        )
    )
    saturday_statement = (
        select(func.count())
        .select_from(Order)
        .where(extract("isodow", Order.order_date) == 6)
    )
    march_saturday_statement = (
        select(func.count())
        .select_from(Order)
        .where(
            Order.order_date >= march_start,
            Order.order_date < april_start,
            extract("isodow", Order.order_date) == 6,
        )
    )

    days_to_ship = Order.shipped_date - Order.order_date
    shipping_summary_statement = (
        select(
            func.count().label("online_orders"),
            func.count(Order.shipped_date).label("orders_with_ship_date"),
            func.count()
            .filter(Order.shipped_date.is_(None))
            .label("orders_without_ship_date"),
            func.count(days_to_ship).label("calculated_day_differences"),
            func.round(func.avg(days_to_ship), 1).label("avg_days_to_ship"),
        )
        .select_from(Order)
        .where(Order.channel == "Online")
    )
    shipping_examples_statement = (
        select(
            Order.order_id,
            Order.order_date,
            Order.shipped_date,
            days_to_ship.label("days_to_ship"),
        )
        .where(
            Order.channel == "Online",
            Order.shipped_date.is_not(None),
        )
        .order_by(Order.order_id)
        .limit(10)
    )
    current_time_statement = select(
        func.current_date(),
        func.current_timestamp(),
        func.current_setting("TimeZone"),
    )

    with SessionLocal() as session:
        print("Sesija — datum, trenutak i vremenska zona:")
        print(session.execute(current_time_statement).one())
        print("Porudžbine u martu 2026:", session.scalar(march_statement))
        print("Sve subotnje porudžbine:", session.scalar(saturday_statement))
        print(
            "Subotnje porudžbine u martu 2026:",
            session.scalar(march_saturday_statement),
        )

        print("Online porudžbine i prosečno vreme do slanja:")
        print(session.execute(shipping_summary_statement).one())

        print("Prvih deset online porudžbina sa datumom slanja:")
        for order_row in session.execute(shipping_examples_statement):
            print(order_row)


if __name__ == "__main__":
    main()
