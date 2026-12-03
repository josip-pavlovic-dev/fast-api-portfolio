from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, Product


def main() -> None:
    row_number_global = (
        func.row_number()
        .over(order_by=(Product.unit_price.desc(), Product.product_id))
        .label("rn")
    )

    global_top = (
        select(
            Product.product_name,
            Product.category_id,
            Product.unit_price,
            row_number_global,
        )
        .order_by(row_number_global)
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
            func.dense_rank().over(order_by=Product.unit_price.desc()).label("dense"),
        )
        .order_by(Product.unit_price.desc(), Product.product_id)
        .limit(15)
    )

    top_per_category_rank = (
        func.row_number()
        .over(
            partition_by=Product.category_id,
            order_by=(Product.unit_price.desc(), Product.product_id),
        )
        .label("rn")
    )

    ranked_products = select(
        Product.product_name,
        Product.category_id,
        Product.unit_price,
        top_per_category_rank,
    ).cte("ranked_products")

    top_two_products = (
        select(ranked_products)
        .where(ranked_products.c.rn <= 2)
        .order_by(ranked_products.c.category_id, ranked_products.c.rn)
    )

    top_three_orders_rank = (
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
            top_three_orders_rank,
        )
        .where(Order.customer_id.is_not(None))
        .cte("ranked_orders")
    )

    top_three_orders = (
        select(ranked_orders)
        .where(ranked_orders.c.rn <= 3)
        .order_by(ranked_orders.c.customer_id, ranked_orders.c.rn)
    )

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

        print("Prvih nekoliko kupaca sa top tri porudžbine:")
        top_three_rows = session.execute(top_three_orders).all()
        print("Broj redova:", len(top_three_rows))
        for row in top_three_rows[:20]:
            print(tuple(row))


if __name__ == "__main__":
    main()
