from sqlalchemy import inspect, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal, engine
from sqlalchemy_postgresql_brightwater.models import Customer, Order, Product


def main() -> None:
    inspector = inspect(engine)
    tables = sorted(inspector.get_table_names(schema="public"))
    print("Tabele u public šemi:", tables)

    print("Kolone tabele orders:")
    for column_info in inspector.get_columns("orders", schema="public"):
        print(
            column_info["name"],
            column_info["type"],
            "NULL" if column_info["nullable"] else "NOT NULL",
        )

    with SessionLocal() as session:
        customers = (
            select(Customer.customer_id, Customer.first_name, Customer.city)
            .where(Customer.city == "Denver")
            .order_by(Customer.customer_id)
            .limit(5)
        )
        print("Kupci iz Denvera:")
        for customer in session.execute(customers):
            print(customer)

        orders = (
            select(Order.order_id, Order.order_date)
            .where(Order.store_id == 3)
            .order_by(Order.order_date.desc(), Order.order_id.desc())
            .limit(10)
        )
        print("Poslednjih deset porudžbina prodavnice 3:")
        for order in session.execute(orders):
            print(order)

        products = (
            select(Product.product_id, Product.sku, Product.unit_price)
            .order_by(Product.product_id)
            .limit(5)
        )
        print("Prvih pet proizvoda:")
        for product in session.execute(products):
            print(product)


if __name__ == "__main__":
    main()
