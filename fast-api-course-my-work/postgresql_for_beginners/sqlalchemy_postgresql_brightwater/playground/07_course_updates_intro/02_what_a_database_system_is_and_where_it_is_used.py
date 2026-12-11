from sqlalchemy import column, select, table
from sqlalchemy_postgresql_brightwater.db.database import engine


def main() -> None:
    customers = table(
        "customers",
        column("customer_id"),
        column("first_name"),
        column("state"),
        schema="public",
    )
    statement = (
        select(customers.c.customer_id, customers.c.first_name, customers.c.state)
        .where(customers.c.state == "TX")
        .order_by(customers.c.customer_id)
        .limit(5)
    )

    with engine.connect() as connection:
        for row in connection.execute(statement):
            print(row)


if __name__ == "__main__":
    main()
