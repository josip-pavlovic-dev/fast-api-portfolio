from sqlalchemy import select
from sqlalchemy.orm import aliased
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Customer


def main() -> None:
    customer = aliased(Customer, name="c")
    statement = (
        select(
            customer.customer_id.label("id"),
            customer.first_name.label("first_name"),
            customer.last_name.label("last_name"),
            customer.city.label("city"),
        )
        .where(customer.city.like("A%"))
        .order_by(customer.last_name, customer.customer_id)
        .limit(5)
    )

    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row)


if __name__ == "__main__":
    main()
