from __future__ import annotations

from datetime import date

from sqlalchemy import case, extract, func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order


def main() -> None:
    austin_store_id = 1
    denver_store_id = 2
    problem_statuses = ("Cancelled", "Returned")
    october_start = date(2026, 10, 1)
    november_start = date(2026, 11, 1)
    september_start = date(2026, 9, 1)
    october_start_for_denver = date(2026, 10, 1)

    weekday = case(
        {
            0: "Sunday",
            1: "Monday",
            2: "Tuesday",
            3: "Wednesday",
            4: "Thursday",
            5: "Friday",
            6: "Saturday",
        },
        value=extract("dow", Order.order_date),
        else_="Unknown",
    ).label("weekday")
    check_flag = case(
        (Order.status.in_(problem_statuses), "CHECK"),
        else_="",
    ).label("check_flag")

    austin_detail_statement = (
        select(
            Order.order_id,
            Order.order_date,
            weekday,
            Order.status,
            check_flag,
        )
        .where(
            Order.store_id == austin_store_id,
            Order.order_date >= october_start,
            Order.order_date < november_start,
        )
        .order_by(Order.order_date, Order.order_id)
    )
    all_store_problem_statement = (
        select(
            Order.order_id,
            Order.store_id,
            Order.order_date,
            Order.status,
        )
        .where(
            Order.store_id.is_not(None),
            Order.order_date >= october_start,
            Order.order_date < november_start,
            Order.status.in_(problem_statuses),
        )
        .order_by(Order.store_id, Order.order_date, Order.order_id)
    )
    other_store_problem_statement = (
        select(
            Order.order_id,
            Order.store_id,
            Order.order_date,
            Order.status,
        )
        .where(
            Order.store_id.is_not(None),
            Order.store_id != austin_store_id,
            Order.order_date >= october_start,
            Order.order_date < november_start,
            Order.status.in_(problem_statuses),
        )
        .order_by(Order.store_id, Order.order_date, Order.order_id)
    )
    austin_summary_statement = (
        select(
            func.count().label("order_count"),
            func.count(Order.shipped_date).label("orders_with_shipped_date"),
            func.min(Order.order_date).label("first_order_date"),
            func.max(Order.order_date).label("last_order_date"),
        )
        .select_from(Order)
        .where(
            Order.store_id == austin_store_id,
            Order.order_date >= october_start,
            Order.order_date < november_start,
        )
    )
    denver_detail_statement = (
        select(
            Order.order_id,
            Order.order_date,
            weekday,
            Order.status,
            check_flag,
        )
        .where(
            Order.store_id == denver_store_id,
            Order.order_date >= september_start,
            Order.order_date < october_start_for_denver,
        )
        .order_by(Order.order_date, Order.order_id)
    )
    denver_problem_statement = (
        select(
            Order.order_id,
            Order.store_id,
            Order.order_date,
            Order.status,
        )
        .where(
            Order.store_id == denver_store_id,
            Order.order_date >= september_start,
            Order.order_date < october_start_for_denver,
            Order.status.in_(problem_statuses),
        )
        .order_by(Order.order_date, Order.order_id)
    )
    denver_summary_statement = (
        select(
            func.count().label("order_count"),
            func.count(Order.shipped_date).label("orders_with_shipped_date"),
            func.min(Order.order_date).label("first_order_date"),
            func.max(Order.order_date).label("last_order_date"),
        )
        .select_from(Order)
        .where(
            Order.store_id == denver_store_id,
            Order.order_date >= september_start,
            Order.order_date < october_start_for_denver,
        )
    )

    with SessionLocal() as session:
        print("Austin, oktobar 2026: detaljni izveštaj")
        for row in session.execute(austin_detail_statement):
            print(row)

        print("\nOktobar 2026: problematične porudžbine svih prodavnica")
        for row in session.execute(all_store_problem_statement):
            print(row)

        print("\nAlternativa: problematične porudžbine osim Austin-a")
        for row in session.execute(other_store_problem_statement):
            print(row)

        print("\nAustin, oktobar 2026: zbirni izveštaj")
        print(session.execute(austin_summary_statement).one())

        print("\nDenver, septembar 2026: detaljni izveštaj")
        for row in session.execute(denver_detail_statement):
            print(row)

        print("\nDenver, septembar 2026: problematični statusi")
        for row in session.execute(denver_problem_statement):
            print(row)

        print("\nDenver, septembar 2026: zbirni izveštaj")
        print(session.execute(denver_summary_statement).one())


if __name__ == "__main__":
    main()
