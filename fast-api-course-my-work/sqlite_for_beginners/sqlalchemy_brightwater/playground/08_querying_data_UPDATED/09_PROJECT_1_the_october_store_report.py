from sqlalchemy import case, func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order


def main() -> None:
    october = (Order.order_date >= "2026-10-01", Order.order_date < "2026-11-01")
    problem_statuses = ("Cancelled", "Returned")
    weekday = case(
        {
            "0": "Sun",
            "1": "Mon",
            "2": "Tue",
            "3": "Wed",
            "4": "Thu",
            "5": "Fri",
            "6": "Sat",
        },
        value=func.strftime("%w", Order.order_date),
        else_="Unknown",
    ).label("day")
    flag = case(
        (Order.status.in_(problem_statuses), "CHECK"),
        else_="",
    ).label("flag")

    detail = (
        select(Order.order_id, Order.order_date, weekday, Order.status, flag)
        .where(Order.store_id == 1, *october)
        .order_by(Order.order_date, Order.order_id)
    )
    problems = (
        select(Order.order_id, Order.order_date, Order.store_id, Order.status)
        .where(
            Order.store_id.is_not(None), *october, Order.status.in_(problem_statuses)
        )
        .order_by(Order.store_id, Order.order_date, Order.order_id)
    )
    summary = (
        select(
            func.count().label("october_orders"),
            func.count(Order.shipped_date).label("with_shipped_date"),
            func.min(Order.order_date).label("first_order"),
            func.max(Order.order_date).label("last_order"),
        )
        .select_from(Order)
        .where(Order.store_id == 1, *october)
    )

    with SessionLocal() as session:
        detail_rows = session.execute(detail).all()
        problem_rows = session.execute(problems).all()
        summary_row = session.execute(summary).one()
        print("Austin:", len(detail_rows))
        print("Sve prodavnice, problemi:", len(problem_rows))
        print("Sažetak:", summary_row)


if __name__ == "__main__":
    main()
