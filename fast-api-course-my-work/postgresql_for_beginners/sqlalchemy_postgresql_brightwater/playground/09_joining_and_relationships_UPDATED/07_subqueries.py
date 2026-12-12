from sqlalchemy import and_, func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import (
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
    product_price_summary = select(
        func.count().label("product_count"),
        func.sum(Product.unit_price).label("sum_price"),
        func.avg(Product.unit_price).label("average_price"),
        func.min(Product.unit_price).label("minimum_price"),
        func.max(Product.unit_price).label("maximum_price"),
    ).select_from(Product)

    returned_customer_ids = select(Order.customer_id).where(
        Order.status == "Returned",
        Order.customer_id.is_not(None),
    )
    returned_customer_count = (
        select(func.count())
        .select_from(Customer)
        .where(Customer.customer_id.in_(returned_customer_ids))
    )
    returned_customers = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Customer.last_name,
            Customer.loyalty_tier,
        )
        .where(Customer.customer_id.in_(returned_customer_ids))
        .order_by(Customer.customer_id)
        .limit(10)
    )

    all_order_customer_ids = select(Order.customer_id)
    not_in_customer_count = (
        select(func.count())
        .select_from(Customer)
        .where(Customer.customer_id.not_in(all_order_customer_ids))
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

    order_count_for_customer = (
        select(func.count())
        .select_from(Order)
        .where(Order.customer_id == Customer.customer_id)
        .scalar_subquery()
    )
    customer_order_counts = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Customer.last_name,
            order_count_for_customer.label("order_count"),
        )
        .order_by(Customer.customer_id)
        .limit(5)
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
        func.round(func.avg(per_customer.c.order_count), 3).label(
            "average_orders_per_customer"
        ),
        func.count().label("customers_count"),
    ).select_from(per_customer)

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

    maxima_by_category = (
        select(
            Product.category_id.label("category_id"),
            func.max(Product.unit_price).label("max_price"),
        )
        .group_by(Product.category_id)
        .subquery("maxima_by_category")
    )
    most_expensive_products = (
        select(
            Category.category_id,
            Category.category_name,
            Product.product_id,
            Product.product_name,
            Product.unit_price,
        )
        .select_from(Category)
        .join(Product, Product.category_id == Category.category_id)
        .join(
            maxima_by_category,
            and_(
                Product.category_id == maxima_by_category.c.category_id,
                Product.unit_price == maxima_by_category.c.max_price,
            ),
        )
        .order_by(Category.category_id, Product.product_id)
    )

    with SessionLocal() as session:
        print("Statistika cena proizvoda:")
        print(session.execute(product_price_summary).one())

        print("\nProizvodi skuplji od prosečne cene:")
        above_average_product_rows = session.execute(above_average_products).all()
        print(f"Broj proizvoda: {len(above_average_product_rows)}")
        for above_average_product_row in above_average_product_rows:
            print(above_average_product_row)

        print("\nBroj kupaca sa vraćenom porudžbinom:")
        print(session.execute(returned_customer_count).scalar_one())
        print("Prvih 10 takvih kupaca:")
        for returned_customer_row in session.execute(returned_customers):
            print(returned_customer_row)

        not_in_count = session.execute(not_in_customer_count).scalar_one()
        print("\nNOT IN rezultat uz NULL (namerno pogrešan za ovo pitanje):")
        print(not_in_count)

        print("\nKupci bez porudžbina pomoću NOT EXISTS:")
        for customer_without_order_row in session.execute(customers_without_orders):
            print(customer_without_order_row)

        print("\nBroj porudžbina po prvih pet kupaca:")
        for customer_order_count_row in session.execute(customer_order_counts):
            print(customer_order_count_row)

        print("\nProsek porudžbina po kupcu:")
        print(session.execute(average_orders_per_customer).one())

        print("\nProizvodi bez stavki porudžbine:")
        for product_without_order_row in session.execute(products_never_ordered):
            print(product_without_order_row)

        print("\nNajskuplji proizvodi po kategoriji:")
        for most_expensive_product_row in session.execute(most_expensive_products):
            print(most_expensive_product_row)


if __name__ == "__main__":
    main()
