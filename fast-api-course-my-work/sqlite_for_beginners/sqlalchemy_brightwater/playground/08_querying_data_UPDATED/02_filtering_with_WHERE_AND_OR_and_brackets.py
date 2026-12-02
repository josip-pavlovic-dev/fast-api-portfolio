from sqlalchemy import func, or_, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order


def main() -> None:
    statement = (
        select(Order.order_id, Order.channel, Order.order_date, Order.status)
        .where(Order.status == "Returned", Order.channel == "Online")
        .order_by(Order.order_id)
    )

    with SessionLocal() as session:
        rows = session.execute(statement).all()
        print("Vraćene online:", len(rows))
        for row in rows[:3]:
            print(row)

    austin_filter = (
        or_(Order.status == "Returned", Order.status == "Cancelled"),
        Order.store_id == 1,
    )

    austin_statement = (
        select(Order.order_id, Order.store_id, Order.status)
        .where(*austin_filter)
        .order_by(Order.order_id)
    )
    count_statement = select(func.count()).select_from(Order).where(*austin_filter)

    with SessionLocal() as session:
        print("Austin:", session.scalar(count_statement))
        for austin_row in session.execute(austin_statement.limit(3)):
            print(austin_row)

    condition = ((Order.status == "Returned") | (Order.status == "Cancelled")) & (
        Order.store_id == 1
    )

    with SessionLocal() as session:
        count = session.scalar(select(func.count()).select_from(Order).where(condition))
        print("Austin:", count)

    with SessionLocal() as session:
        count = session.scalar(
            select(func.count()).select_from(Order).where(Order.store_id.is_(None))
        )
        print("Bez prodavnice:", count)


if __name__ == "__main__":
    main()
