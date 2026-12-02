from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import (
    Category,
    Customer,
    Order,
    OrderItem,
    Product,
)


def main() -> None:
    average_price = select(func.avg(Product.unit_price)).scalar_subquery()
    above_average_products = (
        select(Product.product_id, Product.product_name, Product.unit_price)
        .where(Product.unit_price > average_price)
        .order_by(Product.unit_price.desc(), Product.product_id)
    )

    returned_customer_ids = select(Order.customer_id).where(
        Order.status == "Returned",
        Order.customer_id.is_not(None),
    )
    returned_customers = (
        select(Customer.customer_id, Customer.first_name, Customer.last_name)
        .where(Customer.customer_id.in_(returned_customer_ids))
        .order_by(Customer.customer_id)
        .limit(10)
    )

    customer_has_order = (
        select(1)
        .select_from(Order)
        .where(Order.customer_id == Customer.customer_id)
        .exists()
    )
    customers_without_orders = (
        select(Customer.customer_id, Customer.first_name, Customer.last_name)
        .where(~customer_has_order)
        .order_by(Customer.customer_id)
    )

    per_customer = (
        select(
            Order.customer_id.label("customer_id"),
            func.count().label("order_count"),
        )
        .where(Order.customer_id.is_not(None))
        .group_by(Order.customer_id)
        .subquery("per_customer")
    )
    average_orders_per_customer = select(
        func.round(func.avg(per_customer.c.order_count), 3)
    )

    product_has_order = (
        select(1)
        .select_from(OrderItem)
        .where(OrderItem.product_id == Product.product_id)
        .exists()
    )
    products_never_ordered = (
        select(Product.product_id, Product.product_name)
        .where(~product_has_order)
        .order_by(Product.product_id)
    )

    max_per_category = (
        select(
            Product.category_id.label("category_id"),
            func.max(Product.unit_price).label("max_price"),
        )
        .group_by(Product.category_id)
        .subquery("max_per_category")
    )
    most_expensive_products = (
        select(
            Category.category_name,
            Product.product_id,
            Product.product_name,
            Product.unit_price,
        )
        .join(Product, Product.category_id == Category.category_id)
        .join(
            max_per_category,
            (Product.category_id == max_per_category.c.category_id)
            & (Product.unit_price == max_per_category.c.max_price),
        )
        .order_by(Category.category_id, Product.product_id)
    )

    with SessionLocal() as session:
        print(session.execute(above_average_products).all())
        print(session.execute(returned_customers).all())
        print(session.execute(customers_without_orders).all())
        print(session.execute(average_orders_per_customer).scalar_one())
        print(session.execute(products_never_ordered).all())
        print(session.execute(most_expensive_products).all())


if __name__ == "__main__":
    main()
