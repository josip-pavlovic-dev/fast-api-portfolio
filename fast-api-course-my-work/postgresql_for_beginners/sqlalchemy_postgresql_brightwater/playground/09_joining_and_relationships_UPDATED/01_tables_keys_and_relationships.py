from sqlalchemy import inspect, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal, engine
from sqlalchemy_postgresql_brightwater.models import Order


def main() -> None:
    inspector = inspect(engine)
    for table_name in ("orders", "order_items"):
        print(f"\n{table_name}:")
        print("Primary key:", inspector.get_pk_constraint(table_name))
        print("Foreign keys:", inspector.get_foreign_keys(table_name))
        print("Unique constraints:", inspector.get_unique_constraints(table_name))

    with SessionLocal() as session:
        order = session.scalars(select(Order).where(Order.order_id == 10500)).one()
        print(
            "\nOrder:",
            order.order_id,
            "customer_id=",
            order.customer_id,
            "store_id=",
            order.store_id,
        )

        if order.customer is None:
            print("This order has no customer relationship.")
        else:
            print(
                "Customer:",
                order.customer.customer_id,
                order.customer.first_name,
                order.customer.last_name,
                order.customer.city,
            )

        print("Order items:")
        for item in order.items:
            print(
                item.line_no,
                item.product.product_id,
                item.product.product_name,
                item.quantity,
                item.unit_price,
                item.discount,
            )


if __name__ == "__main__":
    main()
