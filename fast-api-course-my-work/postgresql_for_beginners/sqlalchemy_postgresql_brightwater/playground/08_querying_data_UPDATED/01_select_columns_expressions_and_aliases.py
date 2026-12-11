from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Product


def main() -> None:
    price_cost_difference = Product.unit_price - Product.unit_cost
    statement = (
        select(
            Product.product_id,
            Product.product_name,
            Product.unit_price,
            Product.unit_cost,
            price_cost_difference.label("price_cost_difference"),
            func.round(
                price_cost_difference * 100 / Product.unit_price,
                1,
            ).label("difference_pct"),
        )
        .order_by(Product.product_id)
        .limit(5)
    )

    with SessionLocal() as session:
        print("Prvih pet proizvoda i izračunate vrednosti:")
        for row in session.execute(statement):
            print(
                row.product_id,
                row.product_name,
                row.unit_price,
                row.unit_cost,
                row.price_cost_difference,
                row.difference_pct,
            )

        filtered_statement = (
            select(
                Product.product_id,
                Product.product_name,
                func.round(price_cost_difference, 2).label("price_cost_difference"),
            )
            .where(price_cost_difference > 50)
            .order_by(Product.product_id)
            .limit(3)
        )
        count_statement = (
            select(func.count()).select_from(Product).where(price_cost_difference > 50)
        )

        count = session.scalar(count_statement)
        print("Broj proizvoda sa razlikom većom od 50:", count)
        for row in session.execute(filtered_statement):
            print(row)

        price_with_tax = func.round(Product.unit_price * Decimal("1.08"), 2).label(
            "price_with_tax"
        )
        tax_statement = (
            select(Product.product_name, Product.unit_price, price_with_tax)
            .order_by(Product.product_id)
            .limit(3)
        )
        print("Cena uz nastavnu pretpostavku od 8%:")
        for row in session.execute(tax_statement):
            print(row)


if __name__ == "__main__":
    main()
