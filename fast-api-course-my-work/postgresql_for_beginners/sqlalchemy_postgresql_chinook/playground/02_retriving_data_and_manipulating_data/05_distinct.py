from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Customer


def main() -> None:
    statement = (
        select(Customer.country)
        .distinct()
        .order_by(Customer.country)
    )
    with SessionLocal() as session:
        print(session.scalars(statement).all())


if __name__ == "__main__":
    main()
