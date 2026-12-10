from sqlalchemy import select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Customer

def main() -> None:
    customers_without_company = (
        select(Customer.customer_id, Customer.first_name, Customer.last_name)
        .where(Customer.company.is_(None))
        .order_by(Customer.customer_id)
        .limit(10)
    )
    customers_with_company = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Customer.last_name,
            Customer.company,
        )
        .where(Customer.company.is_not(None))
        .order_by(Customer.customer_id)
        .limit(10)
    )

    with SessionLocal() as session:
        print(
            "Kupci bez upisane kompanije:",
            session.execute(customers_without_company).all(),
        )
        print(
            "Kupci sa upisanom kompanijom:",
            session.execute(customers_with_company).all(),
        )


if __name__ == "__main__":
    main()
