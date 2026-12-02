from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Product


def main() -> None:
    margin = Product.unit_price - Product.unit_cost
    statement = (
        select(
            Product.product_name,
            Product.unit_price,
            Product.unit_cost,
            func.round(margin, 2).label("margin"),
            func.round(margin * 100.0 / Product.unit_price, 1).label("margin_pct"),
        )
        .order_by(Product.product_id)
        .limit(5)
    )

    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row)

    statement = (
        select(Product.product_name, func.round(margin, 2).label("margin"))
        .where(margin > 50)
        .order_by(Product.product_id)
    )

    with SessionLocal() as session:
        rows = session.execute(statement).all()
        print("Broj proizvoda:", len(rows))
        for row in rows[:3]:
            print(row)


if __name__ == "__main__":
    main()
