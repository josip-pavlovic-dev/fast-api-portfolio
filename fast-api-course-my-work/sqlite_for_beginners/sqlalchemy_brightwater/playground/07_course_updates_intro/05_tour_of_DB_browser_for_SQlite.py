from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order


def main() -> None:
    with SessionLocal() as session:
        customers = (
            select(Customer.customer_id, Customer.first_name, Customer.city)
            .where(Customer.city == "Denver")
            .order_by(Customer.customer_id)
            .limit(5)
        )
        for customer_id, first_name, city in session.execute(customers):
            print(customer_id, first_name, city)

        count = session.scalar(
            select(func.count()).select_from(Customer).where(Customer.city == "Denver")
        )
        print("Ukupno u Denveru:", count)

    with SessionLocal() as session:
        statement = (
            select(Order.order_id, Order.order_date)
            .where(Order.store_id == 3)
            .order_by(Order.order_date.desc(), Order.order_id.desc())
            .limit(10)
        )
        for order_id, order_date in session.execute(statement):
            print(order_id, order_date)


if __name__ == "__main__":
    main()
