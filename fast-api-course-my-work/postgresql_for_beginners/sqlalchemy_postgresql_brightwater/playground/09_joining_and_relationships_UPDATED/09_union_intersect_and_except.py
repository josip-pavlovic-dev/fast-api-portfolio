from sqlalchemy import func, literal, select, union_all
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import (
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
        .order_by(
            locations.c.state.asc().nulls_first(),
            locations.c.city.asc().nulls_first(),
        )
        .limit(15)
    )
    unique_location_count = select(func.count()).select_from(locations)

    all_locations = store_locations.union_all(customer_locations).subquery(
        "all_locations"
    )
    all_location_count = select(func.count()).select_from(all_locations)

    common_cities = (
        select(Store.city.label("city"))
        .intersect(select(Customer.city))
        .subquery("common_cities")
    )
    common_city_rows = select(common_cities.c.city).order_by(common_cities.c.city)
    common_locations = (
        select(
            Store.city.label("city"),
            Store.state.label("state"),
        )
        .intersect(select(Customer.city, Customer.state))
        .subquery("common_locations")
    )
    common_location_rows = select(
        common_locations.c.city, common_locations.c.state
    ).order_by(
        common_locations.c.state.asc().nulls_first(),
        common_locations.c.city.asc().nulls_first(),
    )

    unsold_products = (
        select(Product.product_id.label("product_id"))
        .except_(select(OrderItem.product_id))
        .subquery("unsold_products")
    )
    unsold_product_rows = select(unsold_products.c.product_id).order_by(
        unsold_products.c.product_id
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
    ).order_by(
        people.c.last_name.asc().nulls_first(),
        people.c.first_name.asc().nulls_first(),
        people.c.person_type.asc().nulls_first(),
    )
    people_count = select(func.count()).select_from(people)

    left_values = union_all(
        select(literal(1).label("value")),
        select(literal(1)),
        select(literal(1)),
        select(literal(2)),
    ).subquery("left_values")
    right_values = union_all(
        select(literal(1).label("value")),
        select(literal(1)),
        select(literal(3)),
    ).subquery("right_values")
    intersection_all = (
        select(left_values.c.value)
        .intersect_all(select(right_values.c.value))
        .subquery("intersection_all")
    )
    intersection_all_rows = select(intersection_all.c.value).order_by(
        intersection_all.c.value
    )
    difference_all = (
        select(left_values.c.value)
        .except_all(select(right_values.c.value))
        .subquery("difference_all")
    )
    difference_all_rows = select(difference_all.c.value).order_by(
        difference_all.c.value
    )

    precedence_intersection = select(literal(2).label("value")).intersect(
        select(literal(2).label("value"))
    )
    precedence_result = (
        select(literal(1).label("value"))
        .union(precedence_intersection)
        .subquery("precedence_result")
    )
    postgres_precedence_rows = select(precedence_result.c.value).order_by(
        precedence_result.c.value
    )

    null_union_rows = (
        select(literal(None, type_=Store.city.type).label("value"))
        .union(select(literal(None, type_=Store.city.type)))
        .subquery("null_union")
    )
    null_union_count = select(func.count()).select_from(null_union_rows)

    with SessionLocal() as session:
        print("Prvih 15 jedinstvenih lokacija:")
        for location_row in session.execute(first_locations):
            print(location_row)

        print("\nBroj jedinstvenih lokacija i UNION ALL redova:")
        print(session.execute(unique_location_count).scalar_one())
        print(session.execute(all_location_count).scalar_one())

        print("\nZajednički gradovi:")
        for common_city_row in session.execute(common_city_rows):
            print(common_city_row)

        print("\nZajednički parovi grad/država:")
        for common_location_row in session.execute(common_location_rows):
            print(common_location_row)

        print("\nProizvodi koji se ne pojavljuju u stavkama porudžbine:")
        print(session.execute(unsold_product_rows).all())

        print("\nBroj osoba i prva tri reda liste:")
        print(session.execute(people_count).scalar_one())
        print(session.execute(people_list.limit(3)).all())

        print("\nINTERSECT ALL:")
        print(session.execute(intersection_all_rows).all())

        print("\nEXCEPT ALL:")
        print(session.execute(difference_all_rows).all())

        print("\nPostgreSQL prioritet operatora:")
        print(session.execute(postgres_precedence_rows).all())

        print("\nBroj redova iz UNION-a dva NULL-a:")
        print(session.execute(null_union_count).scalar_one())


if __name__ == "__main__":
    main()
