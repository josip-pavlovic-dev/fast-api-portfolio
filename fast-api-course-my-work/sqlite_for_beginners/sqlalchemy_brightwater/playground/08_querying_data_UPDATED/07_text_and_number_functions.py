from sqlalchemy import case, func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Product


def main() -> None:
    email_domain = case(
        (
            func.instr(Customer.email, "@") > 0,
            func.substr(Customer.email, func.instr(Customer.email, "@") + 1),
        ),
        else_=None,
    ).label("email_domain")

    customers_query = (
        select(
            Customer.customer_id,
            (Customer.first_name + " " + Customer.last_name).label("full_name"),
            func.upper(Customer.last_name).label("last_upper"),
            func.length(Customer.first_name).label("name_len"),
            email_domain,
        )
        .order_by(Customer.customer_id)
        .limit(10)
    )

    with SessionLocal() as session:
        customers = session.execute(customers_query).all()
        for customer in customers:
            print(customer)

    label = (func.upper(Product.product_name) + " (" + Product.sku + ")").label("label")
    ratio = func.round(Product.unit_cost / func.nullif(Product.unit_price, 0), 2)
    percentage = func.round(
        100.0 * Product.unit_cost / func.nullif(Product.unit_price, 0), 2
    )

    products_query = (
        select(
            Product.product_id,
            label,
            func.round(Product.unit_price).label("price_rounded"),
            ratio.label("cost_ratio"),
            percentage.label("cost_percent"),
        )
        .order_by(Product.product_id)
        .limit(8)
    )

    with SessionLocal() as session:
        products = session.execute(products_query).all()
        for product in products:
            print(product)


if __name__ == "__main__":
    main()
