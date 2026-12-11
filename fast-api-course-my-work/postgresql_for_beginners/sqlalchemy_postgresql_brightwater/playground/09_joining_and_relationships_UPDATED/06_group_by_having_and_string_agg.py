from sqlalchemy import func, literal, select
from sqlalchemy.dialects.postgresql import aggregate_order_by
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Customer, Employee, Order, Store


def main() -> None:
    orders_by_channel = (
        select(Order.channel, func.count().label("order_count"))
        .group_by(Order.channel)
        .order_by(func.count().desc(), Order.channel)
    )
    orders_by_channel_and_status = (
        select(
            Order.channel,
            Order.status,
            func.count().label("order_count"),
        )
        .group_by(Order.channel, Order.status)
        .order_by(Order.channel, Order.status)
    )
    frequent_customers = (
        select(
            Order.customer_id,
            Customer.first_name,
            Customer.last_name,
            func.count().label("order_count"),
        )
        .select_from(Order)
        .join(Order.customer)
        .where(Order.customer_id.is_not(None))
        .group_by(Order.customer_id, Customer.first_name, Customer.last_name)
        .having(func.count() >= 12)
        .order_by(func.count().desc(), Order.customer_id)
    )
    orders_without_customer = (
        select(Order.customer_id, func.count().label("order_count"))
        .where(Order.customer_id.is_(None))
        .group_by(Order.customer_id)
    )
    teams_by_store = (
        select(
            Store.store_id,
            Store.store_name,
            func.count(Employee.employee_id).label("employee_count"),
            func.string_agg(
                Employee.first_name,
                aggregate_order_by(  # type: ignore[no-untyped-call]
                    literal(", "),
                    Employee.last_name,
                    Employee.first_name,
                    Employee.employee_id,
                ),
            ).label("team"),
        )
        .select_from(Store)
        .outerjoin(Store.employees)
        .group_by(Store.store_id, Store.store_name)
        .order_by(Store.store_id)
    )
    orders_by_status = (
        select(Order.status, func.count().label("order_count"))
        .group_by(Order.status)
        .order_by(func.count().desc(), Order.status)
    )
    high_volume_statuses = (
        select(Order.status, func.count().label("order_count"))
        .group_by(Order.status)
        .having(func.count() > 100)
        .order_by(func.count().desc(), Order.status)
    )
    delivered_orders_by_channel = (
        select(Order.channel, func.count().label("delivered_order_count"))
        .where(Order.status == "Delivered")
        .group_by(Order.channel)
        .having(func.count() >= 100)
        .order_by(func.count().desc(), Order.channel)
    )

    with SessionLocal() as session:
        print("Broj porudžbina po kanalu:")
        for channel_row in session.execute(orders_by_channel):
            print(channel_row)

        print("\nBroj porudžbina po kanalu i statusu:")
        for channel_status_row in session.execute(orders_by_channel_and_status):
            print(channel_status_row)

        print("\nKupci sa najmanje 12 porudžbina:")
        for customer_row in session.execute(frequent_customers):
            print(customer_row)

        print("\nGrupa porudžbina bez kupca:")
        for customerless_row in session.execute(orders_without_customer):
            print(customerless_row)

        print("\nUređeni spiskovi zaposlenih po prodavnici:")
        for store_team_row in session.execute(teams_by_store):
            print(store_team_row)

        print("\nBroj porudžbina po statusu:")
        for status_row in session.execute(orders_by_status):
            print(status_row)

        print("\nStatusi sa više od 100 porudžbina:")
        for high_volume_status_row in session.execute(high_volume_statuses):
            print(high_volume_status_row)

        print("\nIsporučene porudžbine po kanalu, uz HAVING prag:")
        for delivered_channel_row in session.execute(delivered_orders_by_channel):
            print(delivered_channel_row)


if __name__ == "__main__":
    main()
