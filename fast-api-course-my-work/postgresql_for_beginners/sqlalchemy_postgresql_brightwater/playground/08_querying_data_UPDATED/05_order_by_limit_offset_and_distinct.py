from __future__ import annotations

from decimal import Decimal

from sqlalchemy import and_, or_, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Customer, Order, Product


def main() -> None:
    products_by_price = select(
        Product.product_id,
        Product.product_name,
        Product.unit_price,
    ).order_by(Product.unit_price.desc(), Product.product_id.asc())
    first_page_statement = products_by_price.limit(5)
    second_page_statement = products_by_price.limit(5).offset(5)
    third_page_statement = products_by_price.limit(5).offset(10)

    next_page_after_first_statement = (
        select(
            Product.product_id,
            Product.product_name,
            Product.unit_price,
        )
        .where(
            or_(
                Product.unit_price < Decimal("249.00"),
                and_(
                    Product.unit_price == Decimal("249.00"),
                    Product.product_id > 51,
                ),
            )
        )
        .order_by(Product.unit_price.desc(), Product.product_id.asc())
        .limit(5)
    )
    distinct_states_statement = (
        select(Customer.state).distinct().order_by(Customer.state.asc().nulls_last())
    )
    distinct_cities_statement = (
        select(Customer.city).distinct().order_by(Customer.city.asc().nulls_first())
    )
    distinct_statuses_statement = (
        select(Order.status).distinct().order_by(Order.status.asc())
    )
    distinct_on_category_statement = (
        select(
            Product.category_id,
            Product.product_id,
            Product.product_name,
            Product.unit_price,
        )
        .distinct(Product.category_id)
        .order_by(
            Product.category_id,
            Product.unit_price.desc(),
            Product.product_id.asc(),
        )
    )

    with SessionLocal() as session:
        print("Prva stranica proizvoda:")
        for first_page_product in session.execute(first_page_statement):
            print(first_page_product)

        print("Druga stranica proizvoda sa OFFSET:")
        for second_page_product in session.execute(second_page_statement):
            print(second_page_product)

        print("Treća stranica proizvoda:")
        for third_page_product in session.execute(third_page_statement):
            print(third_page_product)

        print("Druga stranica kao keyset nastavak:")
        for next_page_product in session.execute(next_page_after_first_statement):
            print(next_page_product)

        print("Različite države:", session.scalars(distinct_states_statement).all())
        distinct_cities = session.scalars(distinct_cities_statement).all()
        print(
            "Različiti gradovi:",
            len(distinct_cities),
            "uključujući NULL:",
            distinct_cities.count(None),
        )
        print(
            "Različiti statusi:",
            session.scalars(distinct_statuses_statement).all(),
        )

        print("Najskuplji proizvod po kategoriji (PostgreSQL DISTINCT ON):")
        for category_product_row in session.execute(distinct_on_category_statement):
            print(category_product_row)


if __name__ == "__main__":
    main()
