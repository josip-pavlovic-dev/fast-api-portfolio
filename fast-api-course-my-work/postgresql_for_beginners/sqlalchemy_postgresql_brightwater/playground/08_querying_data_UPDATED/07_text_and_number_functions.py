from __future__ import annotations

from decimal import Decimal

from sqlalchemy import case, func, select

from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Customer, Product


def main() -> None:
    email_position = func.strpos(Customer.email, "@")
    email_domain = case(
        (
            email_position > 0,
            func.substr(Customer.email, email_position + 1),
        ),
        else_=None,
    ).label("email_domain")
    full_name = (Customer.first_name + " " + Customer.last_name).label("full_name")
    customers_statement = (
        select(
            Customer.customer_id,
            full_name,
            func.upper(Customer.last_name).label("last_upper"),
            func.length(Customer.first_name).label("name_length"),
            email_domain,
        )
        .order_by(Customer.customer_id)
        .limit(10)
    )

    cleaned_phone = func.replace(
        func.replace(
            func.replace(
                func.replace(Customer.phone, "(", ""),
                ")",
                "",
            ),
            " ",
            "",
        ),
        "-",
        "",
    ).label("digits")
    phones_statement = (
        select(Customer.customer_id, Customer.phone, cleaned_phone)
        .where(Customer.phone.is_not(None))
        .order_by(Customer.customer_id)
        .limit(12)
    )

    zero_price = Decimal("0.00")
    cost_ratio = func.round(
        Product.unit_cost / func.nullif(Product.unit_price, zero_price),
        2,
    ).label("cost_ratio")
    cost_percent = func.round(
        Decimal("100.00")
        * Product.unit_cost
        / func.nullif(Product.unit_price, zero_price),
        2,
    ).label("cost_percent")
    product_statement = (
        select(
            Product.product_id,
            Product.product_name,
            Product.unit_price,
            Product.unit_cost,
            cost_ratio,
            cost_percent,
        )
        .order_by(Product.product_id)
        .limit(8)
    )

    with SessionLocal() as session:
        connection_statement = select(
            func.current_database(),
            func.current_setting("port"),
        )
        print("Ciljna baza i port:", session.execute(connection_statement).one())

        print("Puna imena, velika slova, dužina i domen email adrese:")
        for customer_row in session.execute(customers_statement):
            print(customer_row)

        print("Telefoni posle uklanjanja očekivanih prikaznih znakova:")
        for phone_row in session.execute(phones_statement):
            print(phone_row)

        print("NUMERIC odnos troška i prodajne cene:")
        for product_row in session.execute(product_statement):
            print(product_row)


if __name__ == "__main__":
    main()
