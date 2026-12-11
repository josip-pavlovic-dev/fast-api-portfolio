from sqlalchemy import select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import (
    Category,
    Customer,
    Order,
    OrderItem,
    Product,
)


def main() -> None:
    explicit_customer_statement = (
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
    relationship_customer_statement = (
        select(Order.order_id, Customer.first_name, Customer.last_name)
        .join(Order.customer)
        .order_by(Order.order_id)
        .limit(10)
    )
    order_items_statement = (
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
    product_categories_statement = (
        select(Product.product_name, Category.category_name)
        .join(Product.category)
        .order_by(Category.category_name, Product.product_name)
        .limit(5)
    )

    with SessionLocal() as session:
        print("Porudžbine i kupci — eksplicitan uslov:")
        for customer_row in session.execute(explicit_customer_statement):
            print(customer_row)

        print("\nPorudžbine i kupci — mapirana ORM relacija:")
        for relationship_row in session.execute(relationship_customer_statement):
            print(relationship_row)

        print("\nPorudžbina 10500, stavke i proizvodi:")
        for order_item_row in session.execute(order_items_statement):
            print(order_item_row)

        print("\nProizvodi i kategorije:")
        for product_category_row in session.execute(product_categories_statement):
            print(product_category_row)


if __name__ == "__main__":
    main()
