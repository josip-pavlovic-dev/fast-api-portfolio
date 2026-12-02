from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, OrderItem, Product, Supplier


def main() -> None:
    products_without_orders = (
        select(Product.product_id, Product.product_name, OrderItem.order_id)
        .outerjoin(Product.order_items)
        .where(OrderItem.order_id.is_(None))
        .order_by(Product.product_id)
    )

    with SessionLocal() as session:
        for row in session.execute(products_without_orders):
            print(row)

    october_orders = (
        select(
            Customer.customer_id, Customer.first_name, Order.order_id, Order.order_date
        )
        .outerjoin(Customer.orders.and_(Order.order_date.like("2026-10%")))
        .order_by(Customer.customer_id, Order.order_id)
    )

    with SessionLocal() as session:
        rows = session.execute(october_orders).all()

    print(len(rows))

    orders_with_customer = (
        select(Order.order_id, Customer.customer_id, Customer.first_name)
        .select_from(Order)
        .outerjoin(Order.customer)
        .order_by(Order.order_id)
    )
    with SessionLocal() as session:
        for result in session.execute(orders_with_customer.limit(10)):
            print(result)

    unmatched_products_and_suppliers = (
        select(
            Product.product_id,
            Product.product_name,
            Supplier.supplier_id,
            Supplier.supplier_name,
        )
        .select_from(Product)
        .join(Supplier, Supplier.supplier_id == Product.supplier_id, full=True)
        .where(Product.product_id.is_(None) | Supplier.supplier_id.is_(None))
    )

    with SessionLocal() as session:
        for unmatched_row in session.execute(unmatched_products_and_suppliers):
            print(unmatched_row)


if __name__ == "__main__":
    main()
