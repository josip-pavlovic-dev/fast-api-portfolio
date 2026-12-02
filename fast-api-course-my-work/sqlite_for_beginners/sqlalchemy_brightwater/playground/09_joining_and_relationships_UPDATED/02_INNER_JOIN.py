from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, OrderItem, Product


def main() -> None:
    statement = (
        select(
            Order.order_id,
            Order.order_date,
            Customer.first_name,
            Customer.last_name,
        )
        .join(Customer, Customer.customer_id == Order.customer_id)
        .order_by(Order.order_id)
        .limit(10)
    )

    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row)

    relationship_statement = (
        select(Order.order_id, Customer.first_name)
        .join(Order.customer)
        .order_by(Order.order_id)
        .limit(10)
    )
    with SessionLocal() as session:
        for relationship_row in session.execute(relationship_statement):
            print(relationship_row)

    items_statement = (
        select(
            Order.order_id,
            Product.product_name,
            OrderItem.quantity,
            OrderItem.unit_price,
        )
        .join(Order.items)
        .join(OrderItem.product)
        .where(Order.order_id == 10500)
        .order_by(OrderItem.line_no)
    )
    with SessionLocal() as session:
        for item_row in session.execute(items_statement):
            print(item_row)


if __name__ == "__main__":
    main()
