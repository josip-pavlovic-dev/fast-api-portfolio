from sqlalchemy import inspect, select

from sqlalchemy_brightwater.db.database import SessionLocal, engine
from sqlalchemy_brightwater.models import Order, OrderItem


def main() -> None:
    inspector = inspect(engine)
    for table_name in ("orders", "order_items"):
        print(f"\n{table_name}:")
        print("Primary key:", inspector.get_pk_constraint(table_name))
        print("Foreign keys:", inspector.get_foreign_keys(table_name))

    with SessionLocal() as session:
        order = session.scalars(select(Order).where(Order.order_id == 10500)).one()
        if order.customer is None:
            print("Order 10500 has no customer.")
        else:
            print(
                "Order 10500 customer:",
                order.customer.first_name,
                order.customer.last_name,
            )

        items = (
            select(OrderItem.line_no, OrderItem.product_id, OrderItem.quantity)
            .where(OrderItem.order_id == order.order_id)
            .order_by(OrderItem.line_no)
        )
        print("Order 10500 items:")
        for item_row in session.execute(items):
            print(item_row)


if __name__ == "__main__":
    main()
