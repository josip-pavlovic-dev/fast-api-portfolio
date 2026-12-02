from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, Product


def main() -> None:
    products_by_price = select(
        Product.product_id, Product.product_name, Product.unit_price
    ).order_by(Product.unit_price.desc(), Product.product_id.asc())
    first_page = products_by_price.limit(5)
    second_page = products_by_price.limit(5).offset(5)

    with SessionLocal() as session:
        page_one = session.execute(first_page).all()
        page_two = session.execute(second_page).all()
        print("Prva:", page_one)
        print("Druga:", page_two)

    states_query = select(Customer.state).distinct().order_by(Customer.state)
    statuses_query = select(Order.status).distinct().order_by(Order.status)
    cities_query = (
        select(Customer.customer_id, Customer.city)
        .order_by(Customer.city.asc().nulls_last(), Customer.customer_id.asc())
        .limit(10)
    )

    with SessionLocal() as session:
        states = session.scalars(states_query).all()
        statuses = session.scalars(statuses_query).all()
        cities = session.execute(cities_query).all()
        print("Države:", states)
        print("Statusi:", statuses)
        print("Kupci:", cities)


if __name__ == "__main__":
    main()
