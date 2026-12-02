from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Order, Product


def main() -> None:
    customers = (
        select(func.count())
        .select_from(Customer)
        .where(Customer.state.in_(["TX", "CO", "GA"]))
    )
    january = (
        select(func.count())
        .select_from(Order)
        .where(Order.order_date.between("2026-01-01", "2026-01-31"))
    )

    with SessionLocal() as session:
        print("Kupci:", session.scalar(customers))
        print("Januarske porudžbine:", session.scalar(january))

    like_query = (
        select(Product.product_name, Product.unit_price)
        .where(Product.product_name.like("%pan%"))
        .order_by(Product.product_id)
    )
    glob_query = (
        select(Product.product_name, Product.unit_price)
        .where(Product.product_name.op("GLOB")("*[Pp]an*"))
        .order_by(Product.product_id)
    )

    with SessionLocal() as session:
        like_rows = session.execute(like_query).all()
        glob_rows = session.execute(glob_query).all()
        print("LIKE:", len(like_rows), "GLOB:", len(glob_rows))
        for row in like_rows:
            print(row)


if __name__ == "__main__":
    main()
