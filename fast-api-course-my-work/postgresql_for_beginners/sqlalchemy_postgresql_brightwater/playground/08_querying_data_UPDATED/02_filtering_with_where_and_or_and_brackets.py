from sqlalchemy import func, or_, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order


def main() -> None:
    returned_online = (
        Order.status == "Returned",
        Order.channel == "Online",
    )
    returned_online_statement = (
        select(Order.order_id, Order.channel, Order.order_date, Order.status)
        .where(*returned_online)
        .order_by(Order.order_id)
    )
    returned_online_count = (
        select(func.count()).select_from(Order).where(*returned_online)
    )

    austin_statuses = (
        or_(Order.status == "Returned", Order.status == "Cancelled"),
        Order.store_id == 1,
    )
    austin_statement = (
        select(Order.order_id, Order.store_id, Order.status)
        .where(*austin_statuses)
        .order_by(Order.order_id)
    )
    austin_count = select(func.count()).select_from(Order).where(*austin_statuses)

    austin_bitwise_condition = (
        (Order.status == "Returned") | (Order.status == "Cancelled")
    ) & (Order.store_id == 1)
    austin_bitwise_count = (
        select(func.count()).select_from(Order).where(austin_bitwise_condition)
    )

    store_missing_count = (
        select(func.count()).select_from(Order).where(Order.store_id.is_(None))
    )
    other_store_or_missing = or_(
        Order.store_id != 1,
        Order.store_id.is_(None),
    )
    other_store_or_missing_count = (
        select(func.count()).select_from(Order).where(other_store_or_missing)
    )

    phone_statuses = (
        Order.channel == "Phone",
        or_(Order.status == "Cancelled", Order.status == "Returned"),
    )
    phone_statement = (
        select(Order.order_id, Order.channel, Order.status)
        .where(*phone_statuses)
        .order_by(Order.order_id)
    )
    phone_count = select(func.count()).select_from(Order).where(*phone_statuses)

    with SessionLocal() as session:
        print("Vraćene online porudžbine:", session.scalar(returned_online_count))
        for returned_online_row in session.execute(returned_online_statement.limit(3)):
            print(returned_online_row)

        print("Vraćene ili otkazane porudžbine prodavnice 1:")
        print("Broj redova:", session.scalar(austin_count))
        for austin_row in session.execute(austin_statement.limit(3)):
            print(austin_row)
        print("Isti broj pomoću | i &:", session.scalar(austin_bitwise_count))

        print("Porudžbine bez prodavnice:", session.scalar(store_missing_count))
        print(
            "Druga prodavnica ili bez prodavnice:",
            session.scalar(other_store_or_missing_count),
        )

        print("Telefonske otkazane ili vraćene porudžbine:")
        print("Broj redova:", session.scalar(phone_count))
        for phone_row in session.execute(phone_statement.limit(3)):
            print(phone_row)


if __name__ == "__main__":
    main()
