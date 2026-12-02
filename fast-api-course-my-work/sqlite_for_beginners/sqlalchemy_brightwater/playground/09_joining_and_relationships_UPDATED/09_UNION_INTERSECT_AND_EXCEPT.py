from sqlalchemy import literal, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import (
    Customer,
    Employee,
    OrderItem,
    Product,
    Store,
)


def main() -> None:
    store_locations = select(
        Store.city.label("city"),
        Store.state.label("state"),
    )
    customer_locations = select(Customer.city, Customer.state)
    locations = store_locations.union(customer_locations).subquery("locations")
    first_locations = (
        select(locations.c.city, locations.c.state)
        .order_by(locations.c.state, locations.c.city)
        .limit(15)
    )

    employee_rows = select(
        Employee.first_name.label("first_name"),
        Employee.last_name.label("last_name"),
        literal("employee").label("person_type"),
    )
    customer_rows = select(
        Customer.first_name,
        Customer.last_name,
        literal("customer").label("person_type"),
    )
    people = employee_rows.union_all(customer_rows).subquery("people")
    people_list = select(
        people.c.first_name, people.c.last_name, people.c.person_type
    ).order_by(people.c.last_name, people.c.first_name, people.c.person_type)

    store_cities = (
        select(Store.city.label("city"))
        .intersect(select(Customer.city))
        .subquery("store_cities")
    )
    common_cities = select(store_cities.c.city).order_by(store_cities.c.city)

    unsold_products = (
        select(Product.product_id.label("product_id"))
        .except_(select(OrderItem.product_id))
        .subquery("unsold_products")
    )
    products_never_sold = select(unsold_products.c.product_id).order_by(
        unsold_products.c.product_id
    )

    with SessionLocal() as session:
        print(session.execute(first_locations).all())
        print(session.execute(people_list).all())
        print(session.execute(common_cities).all())
        print(session.execute(products_never_sold).all())


if __name__ == "__main__":
    main()
