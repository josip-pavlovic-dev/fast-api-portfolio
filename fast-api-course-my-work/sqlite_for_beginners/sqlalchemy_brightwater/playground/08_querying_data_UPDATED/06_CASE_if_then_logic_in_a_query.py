from sqlalchemy import case, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order, Product, Store


def main() -> None:
    price_band = case(
        (Product.unit_price >= 150, "Premium"),
        (Product.unit_price >= 50, "Mid-range"),
        else_="Budget",
    ).label("price_band")

    products_query = select(
        Product.product_id, Product.product_name, Product.unit_price, price_band
    ).order_by(Product.unit_price.desc(), Product.product_id.asc())

    with SessionLocal() as session:
        products = session.execute(products_query).all()
        print("Broj proizvoda:", len(products))
        print("Najskuplji:", products[0])

    stage = case(
        {
            "Delivered": "Done",
            "Cancelled": "Problem",
            "Returned": "Problem",
        },
        value=Order.status,
        else_="In progress",
    ).label("stage")

    size_band = case(
        (Store.sq_ft.is_(None), "Unknown"),
        (Store.sq_ft >= 12000, "Large"),
        (Store.sq_ft >= 10000, "Medium"),
        else_="Small",
    ).label("size_band")

    orders_query = (
        select(Order.order_id, Order.status, stage)
        .where(Order.order_date >= "2026-10-25")
        .order_by(Order.order_date, Order.order_id)
    )
    stores_query = select(Store.store_name, Store.sq_ft, size_band).order_by(
        Store.store_id
    )

    with SessionLocal() as session:
        orders = session.execute(orders_query).all()
        stores = session.execute(stores_query).all()
        print("Porudžbina:", len(orders))
        for store in stores:
            print(store)


if __name__ == "__main__":
    main()
