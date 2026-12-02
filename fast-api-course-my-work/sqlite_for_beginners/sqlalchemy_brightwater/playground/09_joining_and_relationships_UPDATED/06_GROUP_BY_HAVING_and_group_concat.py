from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Employee, Order, Store


def main() -> None:
    orders_by_channel = (
        select(Order.channel, func.count().label("order_count"))
        .group_by(Order.channel)
        .order_by(func.count().desc(), Order.channel)
    )

    frequent_customers = (
        select(Order.customer_id, func.count().label("order_count"))
        .where(Order.customer_id.is_not(None))
        .group_by(Order.customer_id)
        .having(func.count() >= 12)
        .order_by(func.count().desc(), Order.customer_id)
    )

    teams_by_store = (
        select(
            Store.store_id,
            Store.store_name,
            func.count(Employee.employee_id).label("employee_count"),
            func.group_concat(Employee.first_name, ", ").label("team"),
        )
        .select_from(Store)
        .outerjoin(Store.employees)
        .group_by(Store.store_id, Store.store_name)
        .order_by(Store.store_id)
    )

    with SessionLocal() as session:
        print(session.execute(orders_by_channel).all())
        print(session.execute(frequent_customers).all())
        print(session.execute(teams_by_store).all())


if __name__ == "__main__":
    main()
