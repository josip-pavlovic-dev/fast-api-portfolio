from sqlalchemy import func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Order, Product


def main() -> None:
    global_row_number = (
        func.row_number()
        .over(order_by=(Product.unit_price.desc(), Product.product_id))
        .label("rn")
    )
    global_top = (
        select(
            Product.product_name,
            Product.category_id,
            Product.unit_price,
            global_row_number,
        )
        .order_by(global_row_number)
        .limit(12)
    )

    ranking = (
        select(
            Product.product_name,
            Product.unit_price,
            func.row_number()
            .over(order_by=(Product.unit_price.desc(), Product.product_id))
            .label("row_num"),
            func.rank().over(order_by=Product.unit_price.desc()).label("rnk"),
            func.dense_rank()
            .over(order_by=Product.unit_price.desc())
            .label("dense_rank"),
        )
        .order_by(Product.unit_price.desc(), Product.product_id)
        .limit(15)
    )

    product_rank = (
        func.row_number()
        .over(
            partition_by=Product.category_id,
            order_by=(Product.unit_price.desc(), Product.product_id),
        )
        .label("rn")
    )
    ranked_products = select(
        Product.product_id,
        Product.product_name,
        Product.category_id,
        Product.unit_price,
        product_rank,
    ).cte("ranked_products")
    top_two_products = (
        select(ranked_products)
        .where(ranked_products.c.rn <= 2)
        .order_by(ranked_products.c.category_id, ranked_products.c.rn)
    )
    top_two_summary = select(
        func.count().label("top_two_rows"),
        func.count(func.distinct(ranked_products.c.category_id)).label(
            "represented_categories"
        ),
    ).where(ranked_products.c.rn <= 2)

    order_rank = (
        func.row_number()
        .over(
            partition_by=Order.customer_id,
            order_by=(Order.order_date.desc(), Order.order_id.desc()),
        )
        .label("rn")
    )
    ranked_orders = (
        select(
            Order.customer_id,
            Order.order_id,
            Order.order_date,
            order_rank,
        )
        .where(Order.customer_id.is_not(None))
        .cte("ranked_orders")
    )
    top_three_orders = (
        select(ranked_orders)
        .where(ranked_orders.c.rn <= 3)
        .order_by(ranked_orders.c.customer_id, ranked_orders.c.rn)
    )
    top_three_summary = select(
        func.count(func.distinct(ranked_orders.c.customer_id)).label(
            "customers_with_orders"
        ),
        func.count().label("top_three_rows"),
    ).where(ranked_orders.c.rn <= 3)

    with SessionLocal() as session:
        print("Globalni top 12:")
        for row in session.execute(global_top):
            print(tuple(row))

        print("ROW_NUMBER, RANK, DENSE_RANK:")
        for row in session.execute(ranking):
            print(tuple(row))

        print("Top dva proizvoda po kategoriji:")
        top_two_rows = session.execute(top_two_products).all()
        print("Broj redova:", len(top_two_rows))
        for row in top_two_rows[:12]:
            print(tuple(row))
        print("Sažetak:", tuple(session.execute(top_two_summary).one()))

        print("Prvih nekoliko kupaca sa top tri porudžbine:")
        top_three_rows = session.execute(top_three_orders).all()
        print("Broj redova:", len(top_three_rows))
        for row in top_three_rows[:20]:
            print(tuple(row))
        print("Sažetak:", tuple(session.execute(top_three_summary).one()))


if __name__ == "__main__":
    main()
