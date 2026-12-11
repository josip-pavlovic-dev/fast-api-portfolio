from datetime import date

from sqlalchemy import func, literal, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Customer, Order, Product


def main() -> None:
    state_codes = ("TX", "CO", "GA")
    state_filter = Customer.state.in_(state_codes)
    state_count_statement = (
        select(func.count()).select_from(Customer).where(state_filter)
    )
    state_breakdown_statement = (
        select(Customer.state, func.count().label("customer_count"))
        .where(state_filter)
        .group_by(Customer.state)
        .order_by(Customer.state)
    )
    other_state_count_statement = (
        select(func.count())
        .select_from(Customer)
        .where(Customer.state.not_in(state_codes))
    )
    missing_state_count_statement = (
        select(func.count()).select_from(Customer).where(Customer.state.is_(None))
    )
    empty_state_count_statement = (
        select(func.count()).select_from(Customer).where(Customer.state.in_([]))
    )

    january_filter = Order.order_date.between(
        date(2026, 1, 1),
        date(2026, 1, 31),
    )
    january_count_statement = (
        select(func.count()).select_from(Order).where(january_filter)
    )
    january_sample_statement = (
        select(Order.order_id, Order.order_date)
        .where(january_filter)
        .order_by(Order.order_date, Order.order_id)
        .limit(3)
    )
    march_filter = Order.order_date.between(
        date(2026, 3, 1),
        date(2026, 3, 7),
    )
    march_count_statement = select(func.count()).select_from(Order).where(march_filter)

    like_filter = Product.product_name.like("%pan%")
    ilike_filter = Product.product_name.ilike("%pan%")
    similar_to_filter = Product.product_name.bool_op("SIMILAR TO")("%[Pp]an%")
    like_count_statement = select(func.count()).select_from(Product).where(like_filter)
    ilike_count_statement = (
        select(func.count()).select_from(Product).where(ilike_filter)
    )
    similar_to_count_statement = (
        select(func.count()).select_from(Product).where(similar_to_filter)
    )
    pattern_sample_statement = (
        select(
            Product.product_id,
            Product.product_name,
            like_filter.label("like_case_sensitive"),
            ilike_filter.label("ilike_case_insensitive"),
            similar_to_filter.label("similar_to_character_class"),
        )
        .where(ilike_filter)
        .order_by(Product.product_id)
    )
    sku_prefix_count_statement = (
        select(func.count()).select_from(Product).where(Product.sku.like("BW-07%"))
    )
    escaped_pattern_statement = select(
        literal("popust 100%").like("%!%%", escape="!").label("literal_percent"),
        literal("item_1").like("item!_1", escape="!").label("literal_underscore"),
    )

    with SessionLocal() as session:
        print("Kupci iz TX, CO ili GA:", session.scalar(state_count_statement))
        print("Raspodela po državi:")
        for state_count_row in session.execute(state_breakdown_statement):
            print(state_count_row)

        print("Kupci iz drugih država:", session.scalar(other_state_count_statement))
        print("Kupci bez države:", session.scalar(missing_state_count_statement))
        print(
            "Rezultat za prazan IN spisak:",
            session.scalar(empty_state_count_statement),
        )

        print("Porudžbine u januaru 2026:", session.scalar(january_count_statement))
        for january_order_row in session.execute(january_sample_statement):
            print(january_order_row)
        print(
            "Porudžbine od 1. do 7. marta:",
            session.scalar(march_count_statement),
        )

        print("LIKE '%pan%':", session.scalar(like_count_statement))
        print("ILIKE '%pan%':", session.scalar(ilike_count_statement))
        print(
            "SIMILAR TO '%[Pp]an%':",
            session.scalar(similar_to_count_statement),
        )
        for product_pattern_row in session.execute(pattern_sample_statement):
            print(product_pattern_row)
        print("SKU sa prefiksom BW-07:", session.scalar(sku_prefix_count_statement))
        print("Doslovni džokeri:", session.execute(escaped_pattern_statement).one())


if __name__ == "__main__":
    main()
