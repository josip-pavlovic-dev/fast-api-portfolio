from sqlalchemy import Numeric, cast, false, func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order, OrderItem, Product, Store


def main() -> None:
    sales_after_discount = func.sum(
        OrderItem.quantity * OrderItem.unit_price * (1 - OrderItem.discount)
    )
    order_item_summary_statement = select(
        func.count().label("order_lines"),
        func.sum(OrderItem.quantity).label("units"),
        func.round(sales_after_discount, 2).label("sales_after_discount"),
        func.round(func.avg(OrderItem.unit_price), 2).label("average_line_price"),
        func.min(OrderItem.unit_price).label("minimum_line_price"),
        func.max(OrderItem.unit_price).label("maximum_line_price"),
    ).select_from(OrderItem)
    weighted_average_statement = select(
        func.avg(OrderItem.unit_price).label("average_line_price"),
        (sales_after_discount / func.sum(OrderItem.quantity)).label(
            "weighted_paid_per_unit"
        ),
    ).select_from(OrderItem)
    integer_division_statement = select(
        func.sum(OrderItem.quantity).op("/")(func.count()).label("integer_quotient"),
        func.avg(OrderItem.quantity).label("numeric_average"),
    ).select_from(OrderItem)

    store_size_summary_statement = select(
        func.count().label("store_rows"),
        func.count(Store.sq_ft).label("sizes_present"),
        func.sum(Store.sq_ft).label("known_square_feet"),
        func.avg(Store.sq_ft).label("average_known_size"),
        (func.sum(Store.sq_ft) / cast(6, Numeric)).label("total_divided_by_six"),
    ).select_from(Store)
    stores_without_size_statement = (
        select(Store.store_id, Store.store_name, Store.sq_ft)
        .where(Store.sq_ft.is_(None))
        .order_by(Store.store_id)
    )

    order_customer_summary_statement = select(
        func.count().label("all_orders"),
        func.count(Order.customer_id).label("orders_with_customer"),
        func.count(Order.customer_id.distinct()).label("unique_customers_in_orders"),
    ).select_from(Order)

    product_seven_summary_statement = (
        select(
            Product.product_id,
            Product.product_name,
            func.count().label("order_lines"),
            func.sum(OrderItem.quantity).label("units_sold"),
            func.avg(OrderItem.discount).label("average_discount_fraction"),
            func.round(func.avg(OrderItem.discount) * 100, 2).label(
                "average_discount_percent"
            ),
            (
                func.sum(OrderItem.quantity * OrderItem.discount)
                / func.sum(OrderItem.quantity)
            ).label("weighted_discount_fraction"),
        )
        .select_from(OrderItem)
        .join(OrderItem.product)
        .where(Product.product_id == 7)
        .group_by(Product.product_id, Product.product_name)
    )
    empty_summary_statement = (
        select(
            func.count().label("input_rows"),
            func.count(OrderItem.quantity).label("non_null_count"),
            func.sum(OrderItem.quantity).label("sum_value"),
            func.avg(OrderItem.quantity).label("average_value"),
            func.min(OrderItem.quantity).label("minimum_value"),
            func.max(OrderItem.quantity).label("maximum_value"),
        )
        .select_from(OrderItem)
        .where(false())
    )

    with SessionLocal() as session:
        order_item_summary = session.execute(order_item_summary_statement).one()
        print("Sažetak svih stavki porudžbina:")
        print(order_item_summary)
        print(
            "Python tip prodaje:",
            type(order_item_summary.sales_after_discount).__name__,
        )

        weighted_average = session.execute(weighted_average_statement).one()
        print("\nProsek po liniji naspram ponderisanog iznosa po jedinici:")
        print(weighted_average)

        integer_division = session.execute(integer_division_statement).one()
        print("\nCelobrojno deljenje naspram AVG(integer):")
        print(integer_division)

        store_size_summary = session.execute(store_size_summary_statement).one()
        print("\nPoznate i nedostajuće veličine prodavnica:")
        print(store_size_summary)
        for store_without_size in session.execute(stores_without_size_statement):
            print(store_without_size)

        order_customer_summary = session.execute(order_customer_summary_statement).one()
        print("\nKupci koji se pojavljuju u porudžbinama:")
        print(order_customer_summary)

        product_seven_summary = session.execute(product_seven_summary_statement).one()
        print("\nPopust i količina za proizvod 7:")
        print(product_seven_summary)

        empty_summary = session.execute(empty_summary_statement).one()
        print("\nAgregati nad praznim ulazom:")
        print(empty_summary)


if __name__ == "__main__":
    main()
